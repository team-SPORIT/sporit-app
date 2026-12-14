import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../constants/api.dart';
import '../models/category.dart' show parseHexColor;
import 'auth_service.dart';

// 그룹 친구가 깨울 때 오는 푸시 알림(FCM).
//
// 지금은 안드로이드에서만 켠다. iOS는 푸시를 받으려면 유료 Apple Developer 계정으로
// APNs 키를 만들어 파이어베이스에 올려야 해서, 계정이 생기면 그때 켠다.
//
// android/app/google-services.json이 없으면 파이어베이스를 켤 수 없다.
// 그때는 푸시만 꺼지고 나머지 앱은 그대로 동작한다.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  // 서버가 보내는 알림도 이 채널로 온다. 중요도를 높여야 화면 위에 잠깐 떠서 보인다.
  static const _channel = AndroidNotificationChannel(
    'wake_up',
    '친구 깨우기',
    description: '그룹 친구가 운동하라고 깨울 때 오는 알림',
    importance: Importance.high,
  );

  // 상태바에 보이는 흰 로고(android/app/src/main/res/drawable-*/ic_stat_sporit.png).
  // 안드로이드가 알림마다 받은 그룹 색으로 칠한다.
  static const _smallIcon = 'ic_stat_sporit';

  final _localNotifications = FlutterLocalNotificationsPlugin();
  bool _isReady = false;

  // 이 기기의 FCM 등록 ID(FID). 서버는 이 값으로 이 기기에 푸시를 보낸다.
  // 앱이 켜질 때 FCM이 알려주는데, 그때 아직 로그인 전일 수 있어서 들고 있다가
  // 로그인이 끝나면 서버에 올린다.
  String? _fid;

  // 알림을 눌러서 앱이 열렸을 때 true가 된다. 홈 화면이 보고 알림 페이지를 연 뒤
  // false로 되돌린다(앱이 꺼져 있었다면 스플래시·로그인을 거쳐야 하므로 바로 열지 않는다).
  final ValueNotifier<bool> openRequested = ValueNotifier(false);

  // 앱을 보고 있는 중에 알림을 받을 때마다 1씩 늘어난다.
  // 알림 페이지가 열려 있으면 이걸 보고 목록을 새로 받는다.
  final ValueNotifier<int> receivedCount = ValueNotifier(0);

  Future<void> init() async {
    if (kIsWeb || !Platform.isAndroid) return;

    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('푸시 알림 꺼짐: 파이어베이스 설정(google-services.json)이 없어요. $e');
      return;
    }

    try {
      await _localNotifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_smallIcon),
        ),
        onDidReceiveNotificationResponse: (_) => openRequested.value = true,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      FirebaseMessaging.onMessage.listen(_showWhileOpen);
      FirebaseMessaging.onMessageOpenedApp.listen(
        (_) => openRequested.value = true,
      );
      // 앱이 켜질 때마다, 그리고 FID가 바뀔 때마다 불린다.
      // 로그인 전이면 올리기가 실패하는데, 로그인 뒤 registerDevice()에서 다시 올린다.
      FirebaseMessaging.instance.onRegistered.listen((fid) {
        debugPrint('푸시 FID 받음: ${_shortFid(fid)}');
        _fid = fid;
        unawaited(_uploadFid(fid));
      });

      // 앱이 꺼져 있다가 알림을 눌러서 켜진 경우
      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();
      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();
      if (initialMessage != null ||
          (launchDetails?.didNotificationLaunchApp ?? false)) {
        openRequested.value = true;
      }

      _isReady = true;
    } catch (e) {
      debugPrint('푸시 알림 준비 실패: $e');
    }
  }

  // 로그인(프로필 동기화)이 끝날 때마다 부른다. 알림 권한을 묻고(안드로이드 13 이상),
  // 이 기기를 FCM에 등록한 뒤 FID를 서버에 올린다. 같은 FID를 다시 올려도 서버가 덮어쓴다.
  Future<void> registerDevice() async {
    if (!_isReady) return;

    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('푸시 등록 안 함: 알림 권한이 거부돼 있어요');
        return;
      }

      // 등록이 끝나면 onRegistered로 FID가 와서 위의 구독이 올린다.
      // 이미 앱을 켤 때 받아둔 FID가 있으면 그것도 지금 바로 올린다.
      await FirebaseMessaging.instance.register();
      final fid = _fid;
      if (fid != null) await _uploadFid(fid);
    } catch (e) {
      debugPrint('푸시 등록 실패: $e');
    }
  }

  // 로그아웃 직전에 부른다(서버 요청에 로그인 정보가 필요해서 로그아웃 전이어야 한다).
  // 다른 사람이 이 기기로 로그인했을 때 이전 사용자의 알림이 오지 않도록
  // 서버에서 이 기기를 지우고 FCM 등록도 해제한다. 다음 로그인 때 다시 등록된다.
  Future<void> unregisterDevice() async {
    if (!_isReady) return;

    try {
      final fid = _fid;
      if (fid != null) {
        await http.delete(
          Uri.parse(Api.pushRegistrations),
          headers: AuthService.instance.authHeaders(json: true),
          body: jsonEncode({'fid': fid}),
        );
      }
      await FirebaseMessaging.instance.unregister();
    } catch (e) {
      debugPrint('푸시 등록 해제 실패: $e');
    } finally {
      _fid = null;
    }
  }

  Future<void> _uploadFid(String fid) async {
    try {
      final response = await http.put(
        Uri.parse(Api.pushRegistrations),
        headers: AuthService.instance.authHeaders(json: true),
        body: jsonEncode({'fid': fid, 'platform': 'android'}),
      );
      debugPrint(
        response.statusCode >= 400
            ? '푸시 등록 실패 (${response.statusCode}): ${_shortFid(fid)}'
            : '푸시 등록 완료: ${_shortFid(fid)}',
      );
    } catch (e) {
      // 아직 로그인 전이면 로그인 정보가 없어서 여기로 온다. 로그인 뒤 다시 올린다.
      debugPrint('푸시 등록 보류: $e');
    }
  }

  // 앱을 보고 있을 때는 안드로이드가 알림을 띄워주지 않아서 직접 띄운다.
  // 앱이 꺼져 있거나 뒤에 있을 때는 서버가 보낸 내용 그대로 안드로이드가 띄운다.
  void _showWhileOpen(RemoteMessage message) {
    debugPrint('푸시 받음(앱 켜진 상태): ${message.notification?.title}');
    receivedCount.value++;

    final notification = message.notification;
    if (notification == null) return;

    final colorHex = message.data['colorHex'] as String?;
    unawaited(
      _localNotifications.show(
        // 알림마다 다른 번호여야 앞의 알림을 덮어쓰지 않는다.
        id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: _smallIcon,
            color: colorHex == null ? null : parseHexColor(colorHex),
          ),
        ),
      ),
    );
  }

  // 로그에는 FID 앞부분만 남긴다.
  String _shortFid(String fid) =>
      fid.length <= 8 ? fid : '${fid.substring(0, 8)}…';
}
