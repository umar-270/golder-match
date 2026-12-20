import 'dart:io';

import 'package:flutter/material.dart';

import '../services/photo_service.dart';
import '../theme/app_theme.dart';
import 'anim.dart';

export 'anim.dart';
export 'background.dart';
export 'brand.dart';

/// Network photo with a branded placeholder, so a failed load never leaves a grey box.
class NetImage extends StatelessWidget {
  const NetImage(
    this.url, {
    super.key,
    this.label = '',
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
  });
  final String url;
  final String label;
  final BoxFit fit;
  final Alignment alignment;
  final double? width, height;

  Widget _placeholder() => Container(
    width: width,
    height: height,
    decoration: const BoxDecoration(gradient: AppGradients.glass),
    alignment: Alignment.center,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: label.isEmpty
          ? const Icon(Icons.favorite_outline_rounded, color: AppColors.peach, size: 32)
          : Padding(
              padding: const EdgeInsets.all(8),
              child: Text(label[0], style: display(34, color: AppColors.peach)),
            ),
    ),
  );

  @override
  Widget build(BuildContext context) => url.startsWith('assets/')
      ? Image.asset(url, fit: fit, alignment: alignment, width: width, height: height)
      : PhotoFiles.isLocal(url)
      ? Image.file(File(PhotoFiles.path(url)), fit: fit, alignment: alignment, width: width, height: height, gaplessPlayback: true, errorBuilder: (_, _, _) => _placeholder())
      : !url.startsWith('http')
      ? _placeholder()
      : Image.network(
    url,
    fit: fit,
    alignment: alignment,
    width: width,
    height: height,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) => _placeholder(),
    frameBuilder: (_, child, frame, sync) => sync
        ? child
        : Stack(
            fit: StackFit.passthrough,
            children: [
              if (frame == null) _placeholder(),
              AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 350), child: child),
            ],
          ),
  );
}

class Avatar extends StatelessWidget {
  const Avatar(this.url, {super.key, this.size = 52, this.label = '', this.online = false, this.ring = false});
  final String url, label;
  final double size;
  final bool online, ring;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (ring)
          DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.rose, boxShadow: roseGlow(.5)),
          ),
        Padding(
          padding: EdgeInsets.all(ring ? 2.5 : 0),
          child: ClipOval(child: NetImage(url, label: label)),
        ),
        if (online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * .26,
              height: size * .26,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.plum, width: 2),
              ),
            ),
          ),
      ],
    ),
  );
}

enum ButtonTone { primary, rose, outline, danger }

class AppButton extends StatelessWidget {
  const AppButton(this.label, {super.key, this.onTap, this.icon, this.tone = ButtonTone.primary, this.busy = false, this.height = 54, this.trailing});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon, trailing;
  final ButtonTone tone;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    final outline = tone == ButtonTone.outline || tone == ButtonTone.danger;
    final fg = tone == ButtonTone.danger ? AppColors.danger : (outline ? AppColors.peach : AppColors.plum);
    final enabled = onTap != null && !busy;
    return Pressable(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: onTap == null ? .5 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height),
            gradient: outline ? null : AppGradients.rose,
            color: outline ? AppColors.card.withValues(alpha: .6) : null,
            border: outline ? Border.all(color: fg.withValues(alpha: .55), width: 1.2) : null,
            boxShadow: outline || onTap == null ? null : roseGlow(.45),
          ),
          child: busy
              ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 8)],
                      Text(
                        label,
                        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      if (trailing != null) ...[const SizedBox(width: 4), Icon(trailing, color: fg, size: 22)],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// Dark glass panel with a rose gold edge; [selected] makes it glow.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.gradient, this.onTap, this.selected = false});
  final Widget child;
  final EdgeInsets padding;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        gradient: gradient ?? AppGradients.glass,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: selected ? AppColors.peach : roseEdge(), width: selected ? 1.8 : 1),
        boxShadow: selected ? roseGlow(.6) : softShadow(.09),
      ),
      child: child,
    );
    return onTap == null ? card : Pressable(onTap: onTap, scale: .98, child: card);
  }
}

/// Translucent panel for use over photos.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 22});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: AppColors.plum.withValues(alpha: .55),
      border: Border.all(color: roseEdge()),
    ),
    child: child,
  );
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.icon, this.color = AppColors.peach, this.selected = false, this.onTap});
  final String label;
  final IconData? icon;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.plum : color;
    final body = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? color : AppColors.card.withValues(alpha: .75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: selected ? 1 : .3)),
        boxShadow: selected ? roseGlow(.3) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 5)],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return onTap == null ? body : Pressable(onTap: onTap, child: body);
  }
}

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Icon(Icons.verified_rounded, size: size, color: AppColors.peach, semanticLabel: 'Verified');
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Row(
      children: [
        Expanded(child: Text(title, style: display(17))),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: count > 0 ? 1 : 0,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutBack,
    child: Container(
      constraints: const BoxConstraints(minWidth: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(10)),
      child: Text(
        '$count',
        style: const TextStyle(color: AppColors.plum, fontSize: 10, fontWeight: FontWeight.w800),
      ),
    ),
  );
}

/// Glass disc with an icon and a floating heart bubble.
class GlassOrb extends StatelessWidget {
  const GlassOrb({super.key, required this.icon, this.size = 132});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size * 1.35,
    height: size * 1.15,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.glass, border: Border.all(color: roseEdge(.55)), boxShadow: roseGlow(.4)),
          child: Icon(icon, size: size * .4, color: AppColors.peach),
        ),
        const Positioned(right: 0, top: 0, child: HeartBubble()),
      ],
    ),
  );
}

class HeartBubble extends StatelessWidget {
  const HeartBubble({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) => Floating(
    distance: 12,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.plumMid.withValues(alpha: .85), border: Border.all(color: roseEdge(.6)), boxShadow: roseGlow(.45)),
      child: Icon(Icons.favorite_rounded, color: const Color(0xFFF58A8F), size: size * .5),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action, this.onAction, this.art, this.actionIcon});
  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;

  /// Replaces the default icon disc.
  final Widget? art;
  final IconData? actionIcon;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .7, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: art ?? Floating(child: GlassOrb(icon: icon)),
          ),
          const SizedBox(height: 22),
          Text(title, textAlign: TextAlign.center, style: display(21)),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, height: 1.5),
          ),
          if (action != null) ...[
            const SizedBox(height: 22),
            SizedBox(width: 250, child: AppButton(action!, icon: actionIcon, onTap: onAction)),
          ],
        ],
      ),
    ),
  );
}

class Dropdown extends StatelessWidget {
  const Dropdown({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
  });
  final String label;
  final IconData icon;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: ValueKey(value),
    initialValue: items.contains(value) ? value : null,
    isExpanded: true,
    borderRadius: BorderRadius.circular(18),
    decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    items: [
      for (final i in items)
        DropdownMenuItem(
          value: i,
          child: Text(i, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged,
    validator: validator,
  );
}

void showToast(BuildContext context, String message, {IconData icon = Icons.check_circle_rounded}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.card,
        duration: const Duration(milliseconds: 2200),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: roseEdge(.6))),
        content: Row(
          children: [
            Icon(icon, color: AppColors.peach),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(color: AppColors.text)),
            ),
          ],
        ),
      ),
    );
}

Future<void> showSuccess(BuildContext context, {required String title, required String message, String button = 'Continue'}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SuccessCheck(),
              Text(title, textAlign: TextAlign.center, style: display(21)),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 20),
              AppButton(button, onTap: () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    );

Future<bool> confirm(BuildContext context, {required String title, required String message, String yes = 'Confirm'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: display(20)),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes, style: const TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    ) ??
    false;
