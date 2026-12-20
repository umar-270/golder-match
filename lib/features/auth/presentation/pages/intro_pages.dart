import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/async_view.dart';
import '../../../../core/widgets/widgets.dart';
import '../session_bloc.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500))..forward();

  Animation<double> _part(double from, double to) => CurvedAnimation(parent: _c, curve: Interval(from, to, curve: Curves.easeOutCubic));

  late final _logo = _part(0, .3), _name = _part(.24, .5), _line = _part(.44, .68), _tagline = _part(.66, .88);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            const Spacer(flex: 2),
            FadeTransition(opacity: _logo, child: const GlowLogo(size: 160)),
            const SizedBox(height: 26),
            FadeTransition(
              opacity: _name,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .5), end: Offset.zero).animate(_name),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(AppInfo.name, style: brandName(42))),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // The line grows out from the heart.
            SizeTransition(sizeFactor: _line, axis: Axis.horizontal, alignment: Alignment.center, child: const HeartDivider()),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _tagline,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(AppInfo.tagline, style: TextStyle(color: AppColors.peach, fontSize: 16, letterSpacing: 2)),
                ),
              ),
            ),
            const Spacer(flex: 2),
            AnimatedBuilder(
              animation: _c,
              builder: (_, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // A wave runs through the three dots twice.
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: Opacity(
                        opacity: .35 + .65 * _wave(i),
                        child: Transform.translate(
                          offset: Offset(0, -6 * _wave(i)),
                          child: const CircleAvatar(radius: 4.5, backgroundColor: AppColors.rose),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    ),
  );

  double _wave(int i) => max(0, sin((_c.value * 2 - i * .18) * 2 * pi));
}

/// Two intro slides with a filling progress bar. Tap to move on sooner.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 7))..forward().whenComplete(_leave);
  bool _left = false;

  void _leave() {
    if (!mounted || _left) return;
    _left = true;
    context.read<SessionBloc>().add(IntroFinished());
  }

  void _tap() {
    if (_c.value < .5) {
      _c.forward(from: .5).whenComplete(_leave);
      setState(() {});
    } else {
      _leave();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Semantics(
      button: true,
      label: 'Continue',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Stack(
            children: [
              Positioned.fill(
                child: AnimatedSwitcher(duration: const Duration(milliseconds: 600), child: _c.value < .5 ? const _CoupleSlide() : const _VerifiedSlide()),
              ),
              Positioned(
                left: 48,
                right: 48,
                bottom: MediaQuery.paddingOf(context).bottom + 26,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: _c.value, minHeight: 7, backgroundColor: AppColors.card, color: AppColors.peach),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CoupleSlide extends StatelessWidget {
  const _CoupleSlide();

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: height * .72,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 1.08, end: 1),
            duration: const Duration(seconds: 4),
            curve: Curves.easeOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
                stops: [0, .22, .74, 1],
              ).createShader(r),
              child: const NetImage('assets/images/couple.jpg', label: AppInfo.name, width: double.infinity, height: double.infinity, alignment: Alignment.topCenter),
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 4),
              const HeartDivider(width: 320, center: Wordmark(size: 62)),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FadeSlideIn(
                  child: Column(
                    children: [
                      Text('Where Privacy\nMeets Connection', textAlign: TextAlign.center, style: display(31, weight: FontWeight.w400)),
                      const SizedBox(height: 14),
                      const HeartDivider(),
                      const SizedBox(height: 14),
                      const Text('Verified profiles. Invitation only.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.text, fontSize: 15)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ],
    );
  }
}

class _VerifiedSlide extends StatelessWidget {
  const _VerifiedSlide();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          const Spacer(flex: 2),
          const GlowLogo(size: 210),
          const SizedBox(height: 14),
          FittedBox(fit: BoxFit.scaleDown, child: Text(AppInfo.name, style: brandName(42))),
          const Spacer(),
          const FadeSlideIn(
            child: Column(
              children: [
                HeartDivider(width: 290, center: Icon(Icons.verified_user_outlined, color: AppColors.gold, size: 40)),
                SizedBox(height: 12),
                Text('Verified Members', style: TextStyle(color: AppColors.gold, fontSize: 15)),
              ],
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    ),
  );
}

/// The stored session could not be checked, usually with no connection.
class StartFailedPage extends StatelessWidget {
  const StartFailedPage({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ErrorRetry(message: message, onRetry: () => context.read<SessionBloc>().add(SessionStarted()))),
  );
}
