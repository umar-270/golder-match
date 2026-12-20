import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Staggered entrance. The delay is folded into the controller, so no timers are left pending.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, this.index = 0, required this.child, this.offset = 24});
  final int index;
  final Widget child;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final int _delay = min(widget.index, 8) * 60;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 420 + _delay),
  )..forward();
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay / (420 + _delay), 1, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    child: widget.child,
    builder: (_, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(offset: Offset(0, widget.offset * (1 - _a.value)), child: child),
    ),
  );
}

/// Press-to-shrink feedback for anything tappable.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = .96});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (mounted && widget.onTap != null) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTap,
    onTapDown: (_) => _set(true),
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    child: AnimatedScale(scale: _down ? widget.scale : 1, duration: const Duration(milliseconds: 110), child: widget.child),
  );
}

class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) => ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (r) => LinearGradient(
        begin: Alignment(-2 + 4 * _c.value, -.3),
        end: Alignment(-1 + 4 * _c.value, .3),
        colors: const [AppColors.card, AppColors.plumMid, AppColors.card],
      ).createShader(r),
      child: child,
    ),
  );
}

/// Gentle continuous float for illustrations.
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.distance = 8});
  final Widget child;
  final double distance;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) =>
        Transform.translate(offset: Offset(0, widget.distance * (Curves.easeInOut.transform(_c.value) - .5)), child: child),
  );
}

/// Success check mark with a short confetti burst.
class SuccessCheck extends StatelessWidget {
  const SuccessCheck({super.key, this.size = 140});
  final double size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1100),
    builder: (_, t, _) => CustomPaint(size: Size.square(size), painter: _SuccessPainter(t)),
  );
}

class _SuccessPainter extends CustomPainter {
  _SuccessPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * .28;
    const colors = [AppColors.rose, AppColors.peach, AppColors.peach, AppColors.success];
    final burst = Curves.easeOut.transform(t);
    for (var i = 0; i < 24; i++) {
      final angle = i * pi / 12;
      final dist = r + (size.width * .22 + (i % 3) * 6) * burst;
      canvas.drawCircle(
        c + Offset(cos(angle), sin(angle)) * dist,
        (i.isEven ? 3.5 : 2.2) * (1 - t * .6),
        Paint()..color = colors[i % 4].withValues(alpha: (1 - t).clamp(0, 1)),
      );
    }
    final pop = Curves.elasticOut.transform((t * 1.4).clamp(0, 1));
    canvas.drawCircle(c, r * pop, Paint()..shader = AppGradients.rose.createShader(Rect.fromCircle(center: c, radius: r)));
    final check = Path()
      ..moveTo(c.dx - r * .45, c.dy + r * .02)
      ..lineTo(c.dx - r * .1, c.dy + r * .36)
      ..lineTo(c.dx + r * .48, c.dy - r * .3);
    final progress = ((t - .3) / .5).clamp(0.0, 1.0);
    for (final m in check.computeMetrics()) {
      canvas.drawPath(
        m.extractPath(0, m.length * progress),
        Paint()
          ..color = AppColors.plum
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 6,
      );
    }
  }

  @override
  bool shouldRepaint(_SuccessPainter old) => old.t != t;
}

/// A band of light that sweeps across [child] now and then.
class Shine extends StatefulWidget {
  const Shine({super.key, required this.child});
  final Widget child;

  @override
  State<Shine> createState() => _ShineState();
}

class _ShineState extends State<Shine> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) {
      final at = _c.value * 4 - 2;
      return ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment(at - .6, -.4),
          end: Alignment(at + .6, .4),
          colors: const [Color(0x00FFFFFF), Color(0xE6FFFFFF), Color(0x00FFFFFF)],
        ).createShader(r),
        child: child,
      );
    },
  );
}

/// A round glow that breathes behind [child].
class PulseRing extends StatefulWidget {
  const PulseRing({super.key, required this.child});
  final Widget child;

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) => DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: roseGlow(.25 + Curves.easeInOut.transform(_c.value) * .6)),
      child: child,
    ),
  );
}
