import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../profiles/domain/profile.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import '../bloc/profile_draft_bloc.dart';

/// The About Me form. Used as the shell tab and as a pushed page.
class AboutMeView extends StatelessWidget {
  const AboutMeView({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => ProfileDraftBloc(c.read<SessionBloc>().state.me),
    child: BlocListener<SessionBloc, SessionState>(
      // Reload when another member is shown or the saved answers change elsewhere.
      listenWhen: (a, b) =>
          a.me.id != b.me.id || a.me.height != b.me.height || !mapEquals(a.me.traits, b.me.traits) || !listEquals(a.me.lookingFor, b.me.lookingFor),
      listener: (context, s) => context.read<ProfileDraftBloc>().add(ProfileDraftChanged(s.me)),
      child: _Form(onBack),
    ),
  );
}

class _Form extends StatelessWidget {
  const _Form(this.onBack);
  final VoidCallback onBack;

  /// Writes only what this screen edits, so photos, filters and the rest are untouched.
  void _save(BuildContext context) {
    final draft = context.read<ProfileDraftBloc>().state;
    final session = context.read<SessionBloc>();
    session.add(ProfileSaved(session.state.me.copyWith(height: draft.height, traits: draft.traits, lookingFor: draft.lookingFor)));
    showSuccess(context, title: 'Saved', message: 'Your profile has been updated.', button: 'Done');
  }

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<ProfileDraftBloc>().state;
    final me = context.watch<SessionBloc>().state.me;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(alignment: Alignment.centerLeft, child: _BackCircle(onBack)),
              const GoldenLogo(size: 48),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('About Me', textAlign: TextAlign.center, style: display(34)),
                const SizedBox(height: 4),
                const Text('Tell us more about yourself', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 15)),
                const SizedBox(height: 18),
                Center(child: _Photo(me)),
                const SizedBox(height: 18),
                TraitFields(draft: draft, onChanged: (p) => context.read<ProfileDraftBloc>().add(ProfileDraftChanged(p))),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
          child: AppButton('Save', onTap: () => _save(context)),
        ),
      ],
    );
  }
}

class _BackCircle extends StatelessWidget {
  const _BackCircle(this.onTap);
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card.withValues(alpha: .6),
    shape: CircleBorder(side: BorderSide(color: roseEdge(.45))),
    child: IconButton(tooltip: 'Back', onPressed: onTap, icon: const Icon(Icons.chevron_left_rounded, color: AppColors.text, size: 28)),
  );
}

/// Ringed photo with a gentle glow and a pencil that opens Edit Profile.
class _Photo extends StatefulWidget {
  const _Photo(this.me);
  final Profile me;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 176,
    child: Stack(
      children: [
        AnimatedBuilder(
          animation: _c,
          builder: (_, child) => DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: roseGlow(.3 + Curves.easeInOut.transform(_c.value) * .55)),
            child: child,
          ),
          child: Avatar(widget.me.photo, size: 176, label: widget.me.name, ring: true),
        ),
        Positioned(
          right: 0,
          bottom: 4,
          child: Material(
            color: AppColors.plum,
            shape: CircleBorder(side: BorderSide(color: roseEdge(.7))),
            child: IconButton(
              tooltip: 'Edit photos',
              onPressed: () => Navigator.pushNamed(context, Routes.editProfile),
              icon: const Icon(Icons.edit_rounded, color: AppColors.text, size: 22),
            ),
          ),
        ),
      ],
    ),
  );
}
