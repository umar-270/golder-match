import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/dependencies.dart';
import '../../../../app/routes.dart';
import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/async_view.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/session_bloc.dart';
import '../../../chat/presentation/open_chat.dart';
import '../../../invitations/domain/invitation.dart';
import '../../../invitations/presentation/invitations_cubit.dart';
import '../../../profiles/domain/profile.dart';
import '../../../profiles/presentation/profile_cubits.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import '../../../safety/presentation/blocked_cubit.dart';
import '../../../safety/presentation/report_sheet.dart';

class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.id, this.args = const DetailArgs()});
  final String id;
  final DetailArgs args;

  @override
  Widget build(BuildContext context) {
    if (args.preview) return _Detail(context.watch<SessionBloc>().state.me, args);
    return BlocProvider(
      create: (c) => ProfileCubit(c.read<Dependencies>().profiles, id)..load(),
      child: BlocBuilder<ProfileCubit, Loadable<Profile>>(
        builder: (context, state) => state.data != null
            ? _Detail(state.data!, args)
            : Scaffold(
                appBar: AppBar(),
                body: state.failed
                    ? ErrorRetry(message: state.error!, onRetry: () => context.read<ProfileCubit>().load())
                    : const ListSkeleton(height: 120, count: 4),
              ),
      ),
    );
  }
}

class _Detail extends StatefulWidget {
  const _Detail(this.profile, this.args);
  final Profile profile;
  final DetailArgs args;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  int _photo = 0;

  Future<void> _menu(String action, Profile p) async {
    if (action == 'report') return showReportSheet(context, p.firstName, userId: p.id);
    final blocked = context.read<BlockedCubit>();
    final navigator = Navigator.of(context);
    final yes = await confirm(
      context,
      title: 'Block ${p.firstName}?',
      message: 'You will no longer see each other in Golden Match. You can unblock in Settings.',
      yes: 'Block',
    );
    if (!yes || !mounted) return;
    final error = await blocked.block(p.id);
    if (!mounted) return;
    showToast(context, error ?? '${p.firstName} has been blocked', icon: Icons.block_rounded);
    if (error == null) navigator.popUntil((route) => route.isFirst);
  }

  Widget _actions(Profile me, Profile p, Invitation? inv) {
    if (inv?.expired ?? false) return const AppButton('Invitation expired', icon: Icons.timer_off_rounded);
    if (inv?.status == InviteStatus.accepted) {
      return AppButton('Open chat', icon: Icons.chat_bubble_rounded, onTap: () => openChat(context, p.id));
    }
    if (inv != null && inv.toId == me.id && inv.status == InviteStatus.pending) {
      return Row(
        children: [
          Expanded(
            child: AppButton('Decline', tone: ButtonTone.danger, onTap: () => respondToInvitation(context, inv, p, accept: false)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppButton('Accept', tone: ButtonTone.rose, onTap: () => respondToInvitation(context, inv, p, accept: true)),
          ),
        ],
      );
    }
    return switch (inv?.status) {
      InviteStatus.declined => const AppButton('Invitation declined'),
      InviteStatus.pending => const AppButton('Invitation sent', icon: Icons.schedule_send_rounded),
      _ when me.gender.canInvite => AppButton('Send invitation', icon: Icons.send_rounded, onTap: () => sendInvitation(context, p)),
      _ => const AppButton('Awaiting his invitation'),
    };
  }

  Widget _gallery(Profile p, bool unlocked) => Stack(
    fit: StackFit.expand,
    children: [
      PageView.builder(
        itemCount: p.photos.length,
        onPageChanged: (i) => setState(() => _photo = i),
        itemBuilder: (_, i) {
          final image = NetImage(p.photos[i], label: p.name);
          if (i == 0) return widget.args.heroTag.isEmpty ? image : Hero(tag: widget.args.heroTag, child: image);
          if (unlocked) return image;
          return Stack(
            fit: StackFit.expand,
            children: [
              ClipRect(
                child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: image),
              ),
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Glass(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_outline_rounded, color: Colors.white, size: 32),
                        SizedBox(height: 8),
                        Text(
                          'Unlocks after an invitation',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      Positioned(
        bottom: 14,
        left: 0,
        right: 0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < p.photos.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _photo ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(color: i == _photo ? AppColors.peach : AppColors.text.withValues(alpha: .55), borderRadius: BorderRadius.circular(6)),
              ),
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final preview = widget.args.preview;
    final p = widget.profile;
    context.watch<InvitationsCubit>();
    final inv = preview ? null : context.read<InvitationsCubit>().withMember(p.id);
    final unlocked = preview || (inv?.live ?? false);
    final details = [
      (Icons.cake_outlined, 'Age', '${p.age} years'),
      (Icons.height_rounded, 'Height', p.height),
      (Icons.school_outlined, 'Education', p.education),
      (Icons.work_outline_rounded, 'Profession', p.profession),
      (Icons.location_city_outlined, 'City', p.city),
      (Icons.favorite_outline_rounded, 'Status', unlocked ? p.maritalStatus : 'Private'),
    ].where((d) => d.$3.isNotEmpty).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: (MediaQuery.sizeOf(context).height * .52).clamp(280, 520),
            backgroundColor: AppColors.plum,
            surfaceTintColor: Colors.transparent,
            leading: const Padding(
              padding: EdgeInsets.all(6),
              child: CircleAvatar(
                backgroundColor: Colors.black38,
                child: BackButton(color: Colors.white),
              ),
            ),
            actions: [
              if (!preview)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: CircleAvatar(
                    backgroundColor: Colors.black38,
                    child: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_horiz_rounded, color: Colors.white),
                      onSelected: (a) => _menu(a, p),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'report',
                          child: ListTile(leading: Icon(Icons.flag_outlined), title: Text('Report')),
                        ),
                        PopupMenuItem(
                          value: 'block',
                          child: ListTile(leading: Icon(Icons.block_rounded), title: Text('Block')),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(background: _gallery(p, unlocked)),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    Flexible(child: Text('${p.name}, ${p.age}', style: display(26))),
                    if (p.verified) const Padding(padding: EdgeInsets.only(left: 8), child: VerifiedBadge(size: 22)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 18, color: AppColors.rose),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(p.city, style: const TextStyle(color: AppColors.muted)),
                    ),
                    VerificationChip(p.verification),
                  ],
                ),
                if (p.about.isNotEmpty) ...[
                  const SectionTitle('About'),
                  FadeSlideIn(
                    child: AppCard(child: Text(p.about, style: const TextStyle(height: 1.55))),
                  ),
                ],
                const SectionTitle('Details'),
                LayoutBuilder(
                  builder: (_, box) => Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < details.length; i++)
                        FadeSlideIn(
                          index: i,
                          child: SizedBox(
                            width: (box.maxWidth - 10) / 2,
                            child: AppCard(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Icon(details[i].$1, color: AppColors.peach, size: 22),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(details[i].$2, style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                                        Text(
                                          details[i].$3,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (p.traits.values.any((v) => v.isNotEmpty)) ...[
                  const SectionTitle('More'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final MapEntry(:key, :value) in p.traits.entries)
                        for (final v in value) Pill(traitLabel(key, v), icon: kTraitIcons[key]),
                    ],
                  ),
                ],
                if (p.lookingFor.isNotEmpty) ...[
                  const SectionTitle('Looking for'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final g in p.lookingFor) Pill(g, icon: Icons.favorite_outline_rounded, color: AppColors.rose)],
                  ),
                ],
                if (p.interests.isNotEmpty) ...[
                  const SectionTitle('Interests'),
                  InterestPills(p.interests),
                ],
                const SizedBox(height: 18),
                AppCard(
                  gradient: AppGradients.glass,
                  child: Row(
                    children: [
                      const Icon(Icons.shield_outlined, color: AppColors.rose),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          unlocked
                              ? 'You can see the full profile because an invitation connects you.'
                              : 'Extra photos and private details are shown only to invited people.',
                          style: const TextStyle(color: Colors.white, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: preview
              ? const Text(
                  'Preview: this is what an invited person sees.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                )
              : Row(
                  children: [
                    ShortlistButton(p.id, size: 54),
                    const SizedBox(width: 12),
                    Expanded(child: _actions(me, p, inv)),
                  ],
                ),
        ),
      ),
    );
  }
}

