import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Glass card of rows separated by hairlines.
class MenuCard extends StatelessWidget {
  const MenuCard(this.items, {super.key, this.danger = const {}});
  final List<(Widget, String, VoidCallback)> items;

  /// Labels drawn in red.
  final Set<String> danger;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: Column(
      children: [
        for (final (i, (icon, title, onTap)) in items.indexed) ...[
          if (i > 0) Divider(height: 1, indent: 14, endIndent: 14, color: roseEdge(.16)),
          FadeSlideIn(
            index: i,
            child: Pressable(
              onTap: onTap,
              scale: .98,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
                child: Row(
                  children: [
                    IconTheme(data: IconThemeData(color: danger.contains(title) ? AppColors.danger : AppColors.peach, size: 24), child: icon),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(title, style: TextStyle(color: danger.contains(title) ? AppColors.danger : AppColors.text, fontWeight: FontWeight.w600, fontSize: 15)),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class CrownIcon extends StatelessWidget {
  const CrownIcon({super.key, this.size = 26, this.color = AppColors.gold});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _CrownPainter(color));
}

class _CrownPainter extends CustomPainter {
  _CrownPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()..color = color;
    canvas.drawPath(
      Path()
        ..moveTo(s * .08, s * .28)
        ..lineTo(s * .31, s * .48)
        ..lineTo(s * .5, s * .16)
        ..lineTo(s * .69, s * .48)
        ..lineTo(s * .92, s * .28)
        ..lineTo(s * .82, s * .72)
        ..lineTo(s * .18, s * .72)
        ..close(),
      paint,
    );
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(s * .18, s * .78, s * .82, s * .88), Radius.circular(s * .04)), paint);
    for (final (x, y) in const [(.08, .25), (.5, .12), (.92, .25)]) {
      canvas.drawCircle(Offset(s * x, s * y), s * .06, paint);
    }
  }

  @override
  bool shouldRepaint(_CrownPainter old) => old.color != color;
}
