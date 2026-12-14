import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/stats_service.dart';
import '../../core/services/workout_session.dart';
import '../../core/utils/duration_format.dart';
import '../../shared/app_colors.dart';
import '../../shared/fire_level.dart';

const _cheerText = '열정이 열심히 불타고 있어요!!';

// 카운트다운은 숫자가 올라갈수록 불이 세지듯 색이 바뀐다.
const _countdownColors = [
  AppColors.fire_yellow,
  AppColors.fire_orange,
  AppColors.fire_red,
];

// 운동 중 화면. 시작 직후에는 3까지 세고, 그 뒤로는 경과 시간을 보여준다.
// 화면을 나갔다 들어와도, 앱을 껐다 켜도 진행 중인 운동이 그대로 이어진다.
class WorkoutTimerScreen extends StatefulWidget {
  const WorkoutTimerScreen({super.key, this.startPhotoPath});

  // 값이 있으면 막 찍은 시작 사진이라는 뜻이다. 카운트다운을 보여준 뒤
  // 그 사진으로 운동을 시작한다(세는 3초가 운동 시간에 포함되지 않도록).
  final String? startPhotoPath;

  @override
  State<WorkoutTimerScreen> createState() => _WorkoutTimerScreenState();
}

class _WorkoutTimerScreenState extends State<WorkoutTimerScreen> {
  static const _countdownSteps = 3;

  Timer? _ticker;
  Timer? _countdownTimer;
  int _countdownStep = 1;
  late bool _isCountingDown = widget.startPhotoPath != null;

  // 이번 주에 이미 기록해 둔 운동 시간(초). 불꽃 색을 홈과 같은 기준으로 정할 때
  // 지금 하는 운동 시간에 더한다. 못 받아오면 지금 운동 시간만으로 정한다.
  int _weeklySeconds = 0;

  @override
  void initState() {
    super.initState();
    _loadWeeklySeconds();
    if (_isCountingDown) {
      _startCountdown();
    } else {
      _startTicker();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadWeeklySeconds() async {
    try {
      final stats = await StatsService.instance.fetchWeekly();
      if (mounted) setState(() => _weeklySeconds = stats.totalSeconds);
    } catch (_) {
      // 색만 덜 정확해질 뿐이라 조용히 넘어간다.
    }
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_countdownStep >= _countdownSteps) {
        timer.cancel();
        _finishCountdown();
        return;
      }
      setState(() => _countdownStep++);
    });
  }

  // 다 세고 난 지금을 운동 시작 시각으로 삼는다.
  Future<void> _finishCountdown() async {
    // 시작 사진을 보관 폴더로 옮기는 동안 기다린다. 기다리지 않고 화면을 바꾸면
    // 아직 운동이 없는 상태로 그려져서 홈으로 되돌려보내진다.
    await WorkoutSessionController.instance.start(widget.startPhotoPath!);
    if (!mounted) return;
    setState(() => _isCountingDown = false);
    _startTicker();
  }

  // 경과 시간은 시작 시각에서 계산하므로, 이 타이머는 화면을 다시 그리기만 한다.
  void _startTicker() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _handlePause() {
    WorkoutSessionController.instance.pause();
    setState(() {});
  }

  void _handleResume() {
    WorkoutSessionController.instance.resume();
    setState(() {});
  }

  void _handleFinish() => context.push('/record/finish');

  @override
  Widget build(BuildContext context) {
    final themeColor = Theme.of(context).colorScheme.primary;
    final session = WorkoutSessionController.instance.value;

    // 기록을 마치고 돌아오는 순간처럼 운동이 끝난 경우에는 홈으로 돌려보낸다.
    // (카운트다운 중에는 아직 운동이 시작되지 않았으므로 그대로 둔다.)
    if (session == null && !_isCountingDown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/home');
      });
      return Scaffold(backgroundColor: themeColor);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = _isCountingDown
        ? _countdownColors[(_countdownStep - 1).clamp(
            0,
            _countdownColors.length - 1,
          )]
        : (isDark ? AppColors.bg0 : AppColors.bg8);

    return PopScope(
      // 운동 중에 뒤로 가기로 빠져나가면 진행 상황을 놓치게 되므로 막는다.
      canPop: false,
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SafeArea(
          // Scaffold는 body에 "최대 이만큼"만 알려주기 때문에, 펴주지 않으면
          // Column이 가장 넓은 자식 크기로 줄어들어 내용이 왼쪽에 몰린다.
          child: SizedBox.expand(
            child: _isCountingDown
                ? _CountdownBody(step: _countdownStep)
                : _RunningBody(
                    session: session!,
                    weeklySeconds: _weeklySeconds,
                    onPause: _handlePause,
                    onResume: _handleResume,
                    onFinish: _handleFinish,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CountdownBody extends StatelessWidget {
  const _CountdownBody({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            '$step',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Infinite',
              fontSize: 150,
              color: AppColors.bg9,
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            _cheerText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.bg9),
          ),
        ],
      ),
    );
  }
}

// 재생 버튼과 정지 버튼 사이 간격.
const _buttonGap = 20.0;

class _RunningBody extends StatelessWidget {
  const _RunningBody({
    required this.session,
    required this.weeklySeconds,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
  });

  final WorkoutSession session;
  final int weeklySeconds;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.bg9 : AppColors.bg1;
    // 일시정지·재생 버튼은 라이트에서 검은 원에 흰 아이콘이다. 다크에서는 검은 원이
    // 바탕에 묻히므로 흰 원에 검은 아이콘으로 뒤집는다. 정지 버튼은 빨강 그대로다.
    final controlColor = isDark ? AppColors.bg9 : AppColors.bg1;
    final controlIconColor = isDark ? AppColors.bg1 : AppColors.bg9;
    final bottomSafeInset = MediaQuery.viewPaddingOf(context).bottom;

    return Column(
      children: [
        const Spacer(flex: 3),
        Image.asset(
          // 흰색 아이콘에 홈과 같은 기준의 불꽃 색을 입힌다.
          // 이번 주에 이미 한 시간에 지금 하는 운동 시간을 더해서 정한다.
          'assets/img/icon/icon_wh.png',
          width: 72,
          color: fireColorForSeconds(weeklySeconds + session.elapsed.inSeconds),
        ),
        const SizedBox(height: 20),
        Text(
          formatSeconds(session.elapsed.inSeconds),
          style: TextStyle(
            fontFamily: 'Infinite',
            fontSize: 52,
            color: textColor,
          ),
        ),
        const Spacer(flex: 4),
        if (session.isPaused)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _CircleButton(
                onTap: onResume,
                color: controlColor,
                // 삼각형은 무게중심이 왼쪽에 쏠려 보여서 살짝 오른쪽으로 민다.
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: _PlayIcon(color: controlIconColor),
                ),
              ),
              const SizedBox(width: _buttonGap),
              _CircleButton(
                onTap: onFinish,
                color: AppColors.redWaring,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.bg9,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          )
        else
          _CircleButton(
            onTap: onPause,
            color: controlColor,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 7),
                  Container(
                    width: 6,
                    height: 24,
                    decoration: BoxDecoration(
                      color: controlIconColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ],
            ),
          ),
        SizedBox(height: 80 + bottomSafeInset),
      ],
    );
  }
}

// 색이 채워진 둥근 버튼. 안에 재생/일시정지/정지 모양이 들어간다.
class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.onTap,
    required this.color,
    required this.child,
  });

  final VoidCallback onTap;
  final Color color;
  final Widget child;

  static const double _size = 76;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        child: child,
      ),
    );
  }
}

// 재생 삼각형. 아이콘 폰트 대신 직접 그려서 크기와 비율을 맞춘다.
class _PlayIcon extends StatelessWidget {
  const _PlayIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(22, 25),
      painter: _PlayIconPainter(color: color),
    );
  }
}

class _PlayIconPainter extends CustomPainter {
  const _PlayIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      // 모서리를 살짝 둥글게 해서 시안의 삼각형과 같은 느낌을 낸다.
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(0, size.height)
      ..close();

    canvas
      ..drawPath(path, paint)
      ..drawPath(path, paint..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_PlayIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
