import 'package:flutter/material.dart';

/// 시연 영상에서 누른 곳이 보이도록 손가락 자리에 동그라미를 그린다.
/// `--dart-define=SHOW_TOUCHES=true`로 빌드할 때만 켜진다.
const bool showTouches = bool.fromEnvironment('SHOW_TOUCHES');

class TouchIndicator extends StatefulWidget {
  const TouchIndicator({super.key, required this.child});

  final Widget child;

  @override
  State<TouchIndicator> createState() => _TouchIndicatorState();
}

class _TouchIndicatorState extends State<TouchIndicator>
    with TickerProviderStateMixin {
  final Map<int, _Touch> _touches = {};

  void _down(PointerDownEvent e) {
    final fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: 1,
    )..addListener(() => setState(() {}));
    setState(() => _touches[e.pointer] = _Touch(e.localPosition, fade));
  }

  void _move(PointerMoveEvent e) {
    final touch = _touches[e.pointer];
    if (touch != null) setState(() => touch.position = e.localPosition);
  }

  // 손을 떼면 서서히 사라진다.
  void _up(PointerEvent e) {
    final touch = _touches[e.pointer];
    if (touch == null) return;
    touch.fade.reverse().whenComplete(() {
      touch.fade.dispose();
      if (mounted && _touches[e.pointer] == touch) {
        setState(() => _touches.remove(e.pointer));
      }
    });
  }

  @override
  void dispose() {
    for (final touch in _touches.values) {
      touch.fade.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _TouchPainter(_touches.values.toList())),
            ),
          ),
        ],
      ),
    );
  }
}

class _Touch {
  _Touch(this.position, this.fade);

  Offset position;
  final AnimationController fade;
}

class _TouchPainter extends CustomPainter {
  _TouchPainter(this.touches);

  final List<_Touch> touches;

  @override
  void paint(Canvas canvas, Size size) {
    for (final touch in touches) {
      final t = touch.fade.value;
      canvas.drawCircle(
        touch.position,
        22,
        Paint()..color = Colors.white.withValues(alpha: 0.45 * t),
      );
      canvas.drawCircle(
        touch.position,
        22,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.35 * t)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_TouchPainter old) => true;
}
