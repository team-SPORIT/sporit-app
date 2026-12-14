import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../fire_level.dart';

// 단계마다 프레임 수와 한 바퀴 도는 시간.
const _frameCount = 9;
const _loopDuration = Duration(milliseconds: 900);

// 프레임 이미지의 가로:세로 비율(300x353). 프레임마다 불꽃 높이가 달라도
// 몸통이 같은 자리에 오도록 모두 같은 크기의 캔버스에 맞춰 두었다.
const _frameAspectRatio = 300 / 353;

String _framePath(int level, int frame) =>
    'assets/img/fire/lv$level/$frame.png';

// 운동 시간에 맞는 색으로 타오르는 불꽃 로고.
// 운동 시간이 0초면 불이 꺼진 회색 로고가 멈춰 있고, 1초부터는 단계별 색의
// 프레임을 이어 붙여 반복한다.
class AnimatedFire extends StatefulWidget {
  const AnimatedFire({super.key, required this.seconds, required this.width});

  // 불꽃 단계를 정하는 운동 시간(초). 홈에서는 이번 주 누적이다.
  final int seconds;
  final double width;

  @override
  State<AnimatedFire> createState() => _AnimatedFireState();
}

class _AnimatedFireState extends State<AnimatedFire>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: _loopDuration,
  );

  int get _level => fireLevelForSeconds(widget.seconds);

  // 프레임을 미리 올려둔 단계. 단계가 바뀔 때만 다시 올린다.
  int? _precachedLevel;

  @override
  void initState() {
    super.initState();
    if (_level > 0) _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheFrames();
  }

  @override
  void didUpdateWidget(AnimatedFire oldWidget) {
    super.didUpdateWidget(oldWidget);
    _precacheFrames();
    if (_level > 0 && !_controller.isAnimating) {
      _controller.repeat();
    } else if (_level == 0 && _controller.isAnimating) {
      _controller.stop();
    }
  }

  // 처음 도는 한 바퀴에서 이미지가 늦게 떠서 깜빡이지 않도록 미리 읽어둔다.
  void _precacheFrames() {
    final level = _level;
    if (level == 0 || level == _precachedLevel) return;
    _precachedLevel = level;
    for (var frame = 0; frame < _frameCount; frame++) {
      precacheImage(AssetImage(_framePath(level, frame)), context);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = _level;

    return SizedBox(
      width: widget.width,
      height: widget.width / _frameAspectRatio,
      child: level == 0
          // 꺼진 불: 첫 단계의 첫 프레임을 회색으로 칠해서 멈춰 둔다.
          ? Image.asset(
              _framePath(1, 0),
              color: AppColors.bg4,
              colorBlendMode: BlendMode.srcIn,
            )
          : AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final frame =
                    (_controller.value * _frameCount).floor() % _frameCount;
                return Image.asset(
                  _framePath(level, frame),
                  // 프레임이 바뀔 때 빈 화면이 끼지 않도록 이전 프레임을 유지한다.
                  gaplessPlayback: true,
                );
              },
            ),
    );
  }
}
