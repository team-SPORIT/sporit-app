import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:kakao_flutter_sdk_share/kakao_flutter_sdk_share.dart';

import '../models/group_invite.dart';
import 'invite_link_controller.dart';

// 카카오톡 공유. 카카오 디벨로퍼스에서 발급한 네이티브 앱 키가
// .env의 KAKAO_NATIVE_APP_KEY에 있어야 동작한다.
class KakaoShareService {
  KakaoShareService._();

  static final KakaoShareService instance = KakaoShareService._();

  // 사용자가 직접 취소한 경우의 오류 코드. 실패가 아니므로 아무것도 띄우지 않는다.
  // - LAUNCH_FAILED: iOS의 "'스포릿'에서 '카카오톡'을(를) 열려고 합니다" 확인창에서
  //   [취소]를 누르면 카카오톡 열기가 실패한 것으로 온다.
  // - CANCELED: 브라우저 공유 화면을 닫은 경우.
  static const _canceledCodes = {'LAUNCH_FAILED', 'CANCELED'};

  static String? get _nativeAppKey {
    final key = dotenv.env['KAKAO_NATIVE_APP_KEY']?.trim();
    return (key == null || key.isEmpty) ? null : key;
  }

  bool _isInitialized = false;

  // 앱 시작 때 한 번 부른다. 키가 없으면 조용히 건너뛰고, 공유 버튼을
  // 눌렀을 때 안내한다(키 없이도 앱의 다른 기능은 쓸 수 있게).
  Future<void> init() async {
    final key = _nativeAppKey;
    if (key == null || _isInitialized) return;
    await KakaoSdk.init(nativeAppKey: key);
    _isInitialized = true;
  }

  // 카카오톡 메시지의 "스포릿 열기"로 들어온 초대를 받는다. 앱 시작 때 한 번 부른다.
  //
  // kakao{앱키}://kakaolink 주소는 카카오 SDK가 먼저 가로채서 Flutter 라우터로는
  // 오지 않고, 이 콜백으로만 온다. 앱이 꺼져 있다가 링크로 열린 경우에도 SDK가
  // 콜백이 등록될 때까지 기다렸다가 넘겨준다.
  void listenForInviteLinks() {
    receiveKakaoScheme((uri) {
      final invite = GroupInvite.fromKakaoLink(uri);
      if (invite != null) InviteLinkController.instance.receive(invite);
    });
  }

  // 그룹 초대 메시지를 카카오톡 공유 화면(친구/채팅방 선택)으로 띄운다.
  Future<void> shareGroupInvite({
    required String groupName,
    required String inviteCode,
    required String? colorHex,
    required int memberCount,
    required int maxMembers,
  }) async {
    if (!_isInitialized) {
      throw Exception('카카오톡 공유 설정이 아직 안 되어 있어요');
    }

    final isAvailable = await ShareClient.instance
        .isKakaoTalkSharingAvailable();
    if (!isAvailable) {
      throw Exception('카카오톡이 설치되어 있지 않아요');
    }

    final params = GroupInvite.toLinkParams(
      code: inviteCode,
      groupName: groupName,
      colorHex: colorHex,
      memberCount: memberCount,
      maxMembers: maxMembers,
    );

    final template = TextTemplate(
      text:
          '[스포릿] \'$groupName\' 그룹에 초대했어요!\n'
          '그룹 코드: $inviteCode\n\n'
          '앱에서 그룹 코드를 입력하면 바로 함께 운동할 수 있어요.',
      // 메시지의 버튼을 누르면 스포릿 앱이 열린다(없으면 스토어로 이동).
      // 받은 사람이 참여 전에 그룹 정보를 볼 수 있도록 이름·색·인원도 담는다.
      link: Link(androidExecutionParams: params, iosExecutionParams: params),
      buttonTitle: '스포릿 열기',
    );

    // SDK 오류 메시지에는 공유 내용 전체가 담긴 아주 긴 주소가 들어 있어서
    // 그대로 화면에 띄우면 안 된다. 자세한 내용은 개발용 로그로만 남긴다.
    try {
      await ShareClient.instance.shareDefault(template: template);
    } on PlatformException catch (e) {
      if (_canceledCodes.contains(e.code)) return;
      debugPrint('[KakaoShare] ${e.code}: ${e.message}');
      throw Exception('카카오톡을 열지 못했어요. 잠시 후 다시 시도해주세요');
    } on KakaoClientException catch (e) {
      if (e.reason == ClientErrorCause.cancelled) return;
      debugPrint('[KakaoShare] $e');
      throw Exception('카카오톡 공유에 실패했어요. 잠시 후 다시 시도해주세요');
    } catch (e) {
      // 앱 키·플랫폼 등록 문제로 카카오 서버가 거절했거나 네트워크 오류 등
      debugPrint('[KakaoShare] $e');
      throw Exception('카카오톡 공유에 실패했어요. 잠시 후 다시 시도해주세요');
    }
  }
}
