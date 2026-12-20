import 'package:flutter/material.dart';

import '../constants.dart';
import '../theme/app_theme.dart';
import 'anim.dart';

/// The Golden Match mark. It carries no text, so the name can change in code.
class GoldenLogo extends StatelessWidget {
  const GoldenLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset('assets/images/logo.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

/// Thin gold line with a small heart (or [center]) in the middle.
class HeartDivider extends StatelessWidget {
  const HeartDivider({super.key, this.width = 220, this.center});
  final double width;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    Widget line(List<Color> colors) => Expanded(
      child: Container(height: 1, decoration: BoxDecoration(gradient: LinearGradient(colors: colors))),
    );
    return SizedBox(
      width: width,
      child: Row(
        children: [
          line([AppColors.gold.withValues(alpha: 0), AppColors.gold]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            // A long name scales down instead of pushing the lines off screen.
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width * .62),
              child: FittedBox(fit: BoxFit.scaleDown, child: center ?? const Icon(Icons.favorite_rounded, size: 13, color: AppColors.peach)),
            ),
          ),
          line([AppColors.gold, AppColors.gold.withValues(alpha: 0)]),
        ],
      ),
    );
  }
}

/// The name in the display serif.
TextStyle brandName(double size) => display(size, weight: FontWeight.w500).copyWith(letterSpacing: size * .03);

/// Logo above the name, for the welcome and sign-in screens.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 46});
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      GoldenLogo(size: size),
      const SizedBox(height: 4),
      Text(AppInfo.name, style: brandName(size * .5)),
    ],
  );
}

/// Small logo and name side by side, for the Profile and Preferences headers.
class BrandRow extends StatelessWidget {
  const BrandRow({super.key});

  @override
  Widget build(BuildContext context) => FadeSlideIn(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const GoldenLogo(size: 30),
        const SizedBox(width: 8),
        Flexible(
          child: Text(AppInfo.name, overflow: TextOverflow.ellipsis, style: brandName(19)),
        ),
      ],
    ),
  );
}

/// The logo over a soft glow, breathing gently.
class GlowLogo extends StatefulWidget {
  const GlowLogo({super.key, this.size = 160});
  final double size;

  @override
  State<GlowLogo> createState() => _GlowLogoState();
}

class _GlowLogoState extends State<GlowLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  late final Animation<double> _pulse = CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _pulse,
      child: GoldenLogo(size: widget.size),
      builder: (_, logo) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: widget.size * .74,
            height: widget.size * .74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppColors.rose.withValues(alpha: .2 + _pulse.value * .3), blurRadius: widget.size * .42, spreadRadius: widget.size * .06)],
            ),
          ),
          Transform.scale(scale: .9 + _pulse.value * .1, child: logo),
        ],
      ),
    ),
  );
}
