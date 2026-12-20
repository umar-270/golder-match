import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/profile.dart';

const kTraitIcons = <String, IconData>{
  'Body type': Icons.checkroom_rounded,
  'Appearance': Icons.auto_awesome_rounded,
  'Languages': Icons.language_rounded,
  'English level': Icons.textsms_rounded,
  'Race / ethnicity': Icons.groups_rounded,
  'Smoking': Icons.smoking_rooms_rounded,
  'Kids': Icons.family_restroom_rounded,
  'Net worth': Icons.diamond_outlined,
};

const _titles = <String, String>{
  'Body type': 'Your body type',
  'Appearance': 'Your appearance',
  'Languages': 'Languages you speak',
  'English level': 'How good is your English',
  'Race / ethnicity': 'Your race / ethnicity',
  'Smoking': 'Do you smoke',
  'Kids': 'How many kids do you have',
  'Net worth': 'Your net worth',
};

/// Chips per row, matching the design.
const _perRow = <String, int>{'Race / ethnicity': 3, 'Net worth': 2, 'Smoking': 3, 'Languages': 5};

/// A saved answer as shown outside the form, where "None" or "Never" needs its question.
String traitLabel(String category, String value) => switch (category) {
  'Smoking' => 'Smoking: $value',
  'Kids' => 'Kids: $value',
  'English level' => 'English: $value',
  'Net worth' => 'Net worth: $value',
  _ => value,
};

int heightCm(Profile p) => (int.tryParse(p.height.split(' ').first) ?? 170).clamp(140, 210);

/// Height, lifestyle and goals as a stack of glass cards.
class TraitFields extends StatelessWidget {
  const TraitFields({super.key, required this.draft, required this.onChanged});
  final Profile draft;
  final ValueChanged<Profile> onChanged;

  List<String> _toggle(List<String> current, String option, bool multi) => current.contains(option)
      ? current.where((o) => o != option).toList()
      : (multi ? [...current, option] : [option]);

  Widget _category(String name) {
    final (multi, options) = kTraits[name]!;
    return _Section(
      icon: kTraitIcons[name]!,
      title: _titles[name]!,
      child: _ChipRows(
        options: options,
        perRow: _perRow[name] ?? 4,
        selected: draft.traits[name] ?? const [],
        onTap: (o) => onChanged(draft.copyWith(traits: {...draft.traits, name: _toggle(draft.traits[name] ?? const [], o, multi)})),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cm = heightCm(draft);
    final sections = <Widget>[
      _Section(
        icon: Icons.accessibility_new_rounded,
        title: 'Your height',
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: roseEdge(.5))),
          child: Text('$cm cm', style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
        ),
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(trackHeight: 6, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12)),
          child: Slider(value: cm.toDouble(), min: 140, max: 210, onChanged: (v) => onChanged(draft.copyWith(height: '${v.round()} cm'))),
        ),
      ),
      for (final name in kTraits.keys.where((k) => k != 'Net worth')) _category(name),
      _Section(
        icon: Icons.favorite_border_rounded,
        title: 'What are you looking for',
        child: _ChipRows(
          options: kLookingFor,
          perRow: 2,
          selected: draft.lookingFor,
          onTap: (o) => onChanged(draft.copyWith(lookingFor: _toggle(draft.lookingFor, o, false))),
        ),
      ),
      _category('Net worth'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, section) in sections.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FadeSlideIn(index: i, child: section),
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child, this.trailing});
  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: 4),
            Icon(icon, color: AppColors.peach, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Text(title, style: const TextStyle(color: AppColors.text, fontSize: 15.5, fontWeight: FontWeight.w600)),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

/// Pills that share each row's width, wider for longer labels.
class _ChipRows extends StatelessWidget {
  const _ChipRows({required this.options, required this.perRow, required this.selected, required this.onTap});
  final List<String> options, selected;
  final int perRow;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var start = 0; start < options.length; start += perRow)
        Padding(
          padding: EdgeInsets.only(top: start == 0 ? 0 : 8),
          child: Row(
            children: [
              for (final (i, o) in options.skip(start).take(perRow).indexed) ...[
                if (i > 0) const SizedBox(width: 7),
                Expanded(
                  flex: perRow == 2 ? 1 : o.length + 6,
                  child: _Chip(o, selected: selected.contains(o), onTap: () => onTap(o)),
                ),
              ],
            ],
          ),
        ),
    ],
  );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Pressable(
      scale: .93,
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.03 : 1,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          height: 40,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: selected ? AppGradients.rose : null,
            color: selected ? null : AppColors.plum.withValues(alpha: .35),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.peach : roseEdge(.3)),
            boxShadow: selected ? roseGlow(.55) : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(color: selected ? AppColors.plum : AppColors.text, fontSize: 13.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
        ),
      ),
    ),
  );
}
