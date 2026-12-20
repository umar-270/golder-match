import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Plum gradient with slowly drifting silk lines and sparkles. Every page sits on one.
class AppBackground extends StatefulWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: AppGradients.background),
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _SilkPainter(_c)),
        ),
        widget.child,
      ],
    ),
  );
}

class _SilkPainter extends CustomPainter {
  _SilkPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  static final _stars = () {
    final random = Random(7);
    return [for (var i = 0; i < 34; i++) (random.nextDouble(), random.nextDouble(), random.nextDouble())];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final phase = t.value * 2 * pi;

    void silk(Path path, double opacity) {
      final shader = const LinearGradient(
        colors: [Color(0x00E89B7A), Color(0xFFF2B8A0), Color(0xFFD9639A), Color(0x00E89B7A)],
      ).createShader(Offset.zero & size);
      // Stacked strokes read as a glow without the cost of a blur.
      for (final (width, alpha) in const [(26.0, .05), (10.0, .09), (1.1, .55)]) {
        canvas.drawPath(
          path,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = Colors.white.withValues(alpha: alpha * opacity),
        );
      }
    }

    for (var i = 0; i < 2; i++) {
      final d = sin(phase + i * 2.1) * 14;
      final lift = i * 20.0;
      silk(
        Path()
          ..moveTo(-20, h * .15 + d + lift)
          ..cubicTo(w * .3, h * .02 - d + lift, w * .62, h * .19 + d + lift, w + 20, h * .035 - d + lift),
        i == 0 ? .8 : .45,
      );
      silk(
        Path()
          ..moveTo(-20, h * .86 - d - lift)
          ..cubicTo(w * .34, h * .99 + d - lift, w * .66, h * .78 - d - lift, w + 20, h * .9 + d - lift),
        i == 0 ? .9 : .5,
      );
    }

    for (final (x, y, s) in _stars) {
      final twinkle = (sin(phase * 3 + s * 20) + 1) / 2;
      canvas.drawCircle(Offset(x * w, y * h), .5 + s * 1.3, Paint()..color = AppColors.gold.withValues(alpha: .12 + twinkle * .5));
    }
  }

  @override
  bool shouldRepaint(_SilkPainter old) => false;
}
