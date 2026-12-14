import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/services/auth_service.dart';
import 'core/services/kakao_share_service.dart';
import 'core/services/push_service.dart';
import 'core/services/splash_gate.dart';
import 'core/services/workout_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  // 그룹 초대를 카카오톡으로 공유할 때 쓴다. .env에 키가 없으면 건너뛴다.
  await KakaoShareService.instance.init();
  // 카카오톡 초대 링크("스포릿 열기")로 들어온 초대를 받는다.
  KakaoShareService.instance.listenForInviteLinks();

  // 친구가 깨울 때 오는 푸시 알림(안드로이드). 파이어베이스 설정 파일이 없으면 건너뛴다.
  await PushService.instance.init();

  // 운동 중에 앱을 껐다 켜도 이어서 보여줄 수 있도록 되살린다.
  await WorkoutSessionController.instance.load();

  // 로그인 감지 -> 동기화 -> 화면 이동을 앱 전체에서 한 번만, 특정 화면 생명주기와
  // 무관하게 처리하도록 앱 시작 시점에 딱 한 번 등록한다.
  AuthService.instance.startSignInListener();

  // 스플래시 최소 노출 시간은 화면이 실제로 뜨는 이 시점부터 잰다.
  SplashGate.instance.start();

  runApp(const MyApp());
}
