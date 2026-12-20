import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../invitations/domain/invitation.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import '../../membership/presentation/membership_bloc.dart';
import '../../notifications/domain/app_notification.dart';
import '../../notifications/presentation/notification_bloc.dart';
import '../../shortlist/presentation/shortlist_bloc.dart';
import '../domain/profile.dart';

export 'trait_fields.dart';

const kFreeInvitations = 8;

const kInterests = <String, IconData>{
  'Travel': Icons.flight_takeoff_rounded,
  'Reading': Icons.menu_book_rounded,
  'Coffee': Icons.local_cafe_outlined,
  'Cooking': Icons.restaurant_rounded,
  'Music': Icons.music_note_rounded,
  'Gardening': Icons.local_florist_outlined,
  'Fitness': Icons.fitness_center_rounded,
  'Photography': Icons.photo_camera_outlined,
  'Art': Icons.palette_outlined,
  'Movies': Icons.movie_outlined,
  'Poetry': Icons.history_edu_rounded,
  'Volunteering': Icons.volunteer_activism_outlined,
  'Hiking': Icons.terrain_rounded,
};

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  return '${d.inDays}d';
}

class InterestPills extends StatelessWidget {
  const InterestPills(this.interests, {super.key});
  final List<String> interests;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [for (final i in interests) Pill(i, icon: kInterests[i] ?? Icons.favorite_outline_rounded)],
  );
}

class ShortlistButton extends StatelessWidget {
  const ShortlistButton(this.id, {super.key, this.size = 44});
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final saved = context.select((ShortlistBloc b) => b.state.contains(id));
    return Semantics(
      button: true,
      label: saved ? 'Remove from shortlist' : 'Add to shortlist',
      child: Pressable(
        scale: .85,
        onTap: () {
          context.read<ShortlistBloc>().add(ShortlistToggled(id));
          showToast(context, saved ? 'Removed from shortlist' : 'Saved to shortlist', icon: Icons.favorite_rounded);
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: AppColors.plum.withValues(alpha: .7), shape: BoxShape.circle, border: Border.all(color: roseEdge(.6))),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (c, a) => ScaleTransition(
              scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
              child: c,
            ),
            child: Icon(
              saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(saved),
              color: saved ? AppColors.danger : AppColors.peach,
              size: size * .5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sends an invitation, enforcing the free allowance for men without a plan.
Future<void> sendInvitation(BuildContext context, Profile to) async {
  final me = context.read<SessionBloc>().state.me;
  final invitations = context.read<InvitationBloc>();
  final member = context.read<MembershipBloc>().state.isMember;
  if (me.gender == Gender.male && !member && invitations.state.involving(me.id).length >= kFreeInvitations) {
    final upgrade = await confirm(
      context,
      title: 'Free invitations used',
      message: 'Choose a membership plan to keep sending invitations.',
      yes: 'View plans',
    );
    if (upgrade && context.mounted) Navigator.pushNamed(context, Routes.membership);
    return;
  }
  final note = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _NoteSheet(to),
  );
  if (note == null || !context.mounted) return;
  invitations.add(InvitationSent(me.id, to.id, note.trim()));
  await showSuccess(context, title: 'Invitation sent', message: '${to.firstName} will be notified. Chat unlocks if they accept.');
}

class _NoteSheet extends StatefulWidget {
  const _NoteSheet(this.to);
  final Profile to;
  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(22, 22, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(widget.to.photo, size: 80, label: widget.to.name),
          const SizedBox(height: 12),
          Text('Invite ${widget.to.firstName}', style: display(21)),
          const SizedBox(height: 14),
          TextField(
            controller: _note,
            maxLines: 3,
            maxLength: 160,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Add a respectful note (optional)'),
          ),
          const SizedBox(height: 8),
          AppButton('Send invitation', icon: Icons.send_rounded, onTap: () => Navigator.pop(context, _note.text)),
        ],
      ),
    ),
  );
}

void respondToInvitation(BuildContext context, Invitation inv, Profile other, {required bool accept, bool simulated = false}) {
  context.read<InvitationBloc>().add(InvitationResponded(inv, accept: accept));
  if (!accept) {
    showToast(context, 'Invitation declined politely', icon: Icons.close_rounded);
    return;
  }
  context.read<NotificationBloc>().add(
    NotificationAdded(
      AppNotification(
        type: NoticeType.accepted,
        title: 'Invitation accepted',
        body: 'You and ${other.firstName} are now matched. Chat is open.',
        time: DateTime.now(),
        forMen: simulated || other.gender == Gender.lgbtq,
        forWomen: !simulated || other.gender == Gender.lgbtq,
      ),
    ),
  );
  showSuccess(context, title: 'It is a match', message: 'You and ${other.firstName} can now chat.', button: 'Lovely');
}

/// Grid of up to six photos with add, delete and main badge.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({super.key, required this.photos, required this.samples, required this.onChanged, this.label = ''});
  final List<String> photos, samples;
  final String label;
  final ValueChanged<List<String>> onChanged;

  void _add(BuildContext context) {
    final free = samples.where((s) => !photos.contains(s)).toList();
    if (free.isEmpty) return showToast(context, 'No more sample photos', icon: Icons.photo_outlined);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text('Add Photo', style: display(19)),
            for (final (title, icon, camera) in const [
              ('Upload from Gallery', Icons.photo_library_outlined, false),
              ('Use Camera', Icons.photo_camera_outlined, true),
            ])
              ListTile(
                leading: Icon(icon, color: AppColors.peach),
                title: Text(title),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picked = await showDialog<String>(context: context, builder: (_) => _SamplePicker(free, camera: camera, label: label));
                  if (picked != null) onChanged([...photos, picked]);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    childAspectRatio: 1.38,
    children: [
      for (var i = 0; i < 6; i++)
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: i < photos.length
              ? Stack(
                  key: ValueKey(photos[i]),
                  fit: StackFit.expand,
                  children: [
                    Pressable(
                      onTap: () => onChanged([photos[i], ...photos.where((p) => p != photos[i])]),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.peach, width: 1.2)),
                        child: ClipRRect(borderRadius: BorderRadius.circular(20), child: NetImage(photos[i], label: label, alignment: const Alignment(0, -.5))),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Semantics(
                        button: true,
                        label: 'Delete photo',
                        child: Pressable(
                          onTap: () => onChanged([...photos]..removeAt(i)),
                          child: const CircleAvatar(radius: 14, backgroundColor: AppColors.peach, child: Icon(Icons.close_rounded, size: 18, color: AppColors.plum)),
                        ),
                      ),
                    ),
                    if (i == 0) const Positioned(bottom: 6, left: 6, child: Pill('Main', color: AppColors.rose, selected: true)),
                  ],
                )
              : Semantics(
                  key: ValueKey('empty$i'),
                  button: true,
                  label: 'Add photo',
                  child: Pressable(
                    onTap: () => _add(context),
                    child: Container(
                      decoration: BoxDecoration(gradient: AppGradients.glass, borderRadius: BorderRadius.circular(20), border: Border.all(color: roseEdge())),
                      child: const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(Icons.photo_camera_outlined, color: AppColors.peach, size: 32),
                          Align(alignment: Alignment(.3, .35), child: Icon(Icons.add_circle_rounded, size: 17, color: AppColors.rose)),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
    ],
  );
}

/// Stands in for the system gallery or camera.
class _SamplePicker extends StatelessWidget {
  const _SamplePicker(this.samples, {required this.camera, required this.label});
  final List<String> samples;
  final bool camera;
  final String label;

  @override
  Widget build(BuildContext context) => Dialog(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(camera ? 'Camera (demo)' : 'Gallery (demo)', style: display(18)),
          const SizedBox(height: 14),
          if (camera) ...[
            SizedBox(height: 220, width: 200, child: ClipRRect(borderRadius: BorderRadius.circular(22), child: NetImage(samples.first, label: label))),
            const SizedBox(height: 14),
            AppButton('Take photo', icon: Icons.camera_rounded, onTap: () => Navigator.pop(context, samples.first)),
          ] else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in samples)
                  Pressable(
                    onTap: () => Navigator.pop(context, s),
                    child: ClipRRect(borderRadius: BorderRadius.circular(14), child: NetImage(s, label: label, width: 70, height: 84)),
                  ),
              ],
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ],
      ),
    ),
  );
}

/// Education, work, status and interests.
class BackgroundFields extends StatelessWidget {
  const BackgroundFields({super.key, required this.draft, required this.onChanged});
  final Profile draft;
  final ValueChanged<Profile> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Dropdown(label: 'Education', icon: Icons.school_outlined, value: draft.education, items: kEducation, onChanged: (v) => onChanged(draft.copyWith(education: v))),
      const SizedBox(height: 14),
      Dropdown(label: 'Profession', icon: Icons.work_outline_rounded, value: draft.profession, items: kProfessions, onChanged: (v) => onChanged(draft.copyWith(profession: v))),
      const SizedBox(height: 14),
      Dropdown(label: 'Marital status', icon: Icons.favorite_outline_rounded, value: draft.maritalStatus, items: kMarital, onChanged: (v) => onChanged(draft.copyWith(maritalStatus: v))),
      const SectionTitle('Interests'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in kInterests.entries)
            Pill(
              e.key,
              icon: e.value,
              selected: draft.interests.contains(e.key),
              onTap: () => onChanged(
                draft.copyWith(
                  interests: draft.interests.contains(e.key) ? draft.interests.where((i) => i != e.key).toList() : [...draft.interests, e.key],
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

class VerificationChip extends StatelessWidget {
  const VerificationChip(this.status, {super.key});
  final Verification status;

  @override
  Widget build(BuildContext context) => switch (status) {
    Verification.verified => const Pill('Verified', icon: Icons.verified_rounded, color: AppColors.success),
    Verification.pending => const Pill('Verification pending', icon: Icons.hourglass_top_rounded, color: AppColors.warning),
    Verification.none => const Pill('Not verified', icon: Icons.shield_outlined, color: AppColors.muted),
  };
}

/// Circular completion ring around an avatar.
class CompletionRing extends StatelessWidget {
  const CompletionRing({super.key, required this.value, required this.child, this.size = 128});
  final double value, size;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (_, v, child) => CustomPaint(
      painter: _RingPainter(v),
      child: SizedBox.square(
        dimension: size,
        child: Padding(padding: const EdgeInsets.all(10), child: child),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = AppColors.peach;
    canvas.drawArc(r.deflate(3), 0, 2 * pi, false, paint);
    canvas.drawArc(r.deflate(3), -pi / 2, 2 * pi * value, false, paint..color = AppColors.rose);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

/// Lets a demo user experience both sides of the invitation flow.
class RoleSwitch extends StatelessWidget {
  const RoleSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final gender = context.select((SessionBloc b) => b.state.gender);
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text('Demo view', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
          for (final (g, label, _) in const [
            (Gender.male, 'Man', Icons.male_rounded),
            (Gender.female, 'Woman', Icons.female_rounded),
            (Gender.lgbtq, 'LGBTQ+', Icons.transgender_rounded),
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Pill(label, selected: gender == g, onTap: () => context.read<SessionBloc>().add(GenderSwitched(g))),
              ),
            ),
        ],
      ),
    );
  }
}

/// Time left to answer an invitation; refreshes itself.
class ExpiryChip extends StatefulWidget {
  const ExpiryChip(this.invitation, {super.key});
  final Invitation invitation;

  @override
  State<ExpiryChip> createState() => _ExpiryChipState();
}

class _ExpiryChipState extends State<ExpiryChip> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.invitation.expiresAt.difference(DateTime.now());
    if (left.isNegative) return const Pill('Expired', icon: Icons.timer_off_rounded, color: AppColors.muted);
    final text = left.inHours > 0 ? '${left.inHours}h ${left.inMinutes % 60}m left' : '${left.inMinutes}m left';
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.plum.withValues(alpha: .75), borderRadius: BorderRadius.circular(20)),
      child: Pill(text, icon: Icons.timer_outlined, color: AppColors.danger),
    );
  }
}
