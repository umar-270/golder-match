import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../account/presentation/bloc/settings_bloc.dart';
import '../../account/presentation/pages/about_me_view.dart';
import '../../account/presentation/pages/profile_tab.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../chat/presentation/chat_bloc.dart';
import '../../chat/presentation/chats_page.dart';
import '../../discover/presentation/pages/home_tab.dart';
import '../../invitations/domain/invitation.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import '../../invitations/presentation/invitations_tab.dart';

class TabSelected {
  TabSelected(this.index);
  final int index;
}

class NavBloc extends Bloc<TabSelected, int> {
  NavBloc() : super(0) {
    on<TabSelected>((e, emit) => emit(e.index));
  }
}

class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NavBloc(),
    child: BlocBuilder<NavBloc, int>(
      builder: (context, index) {
        // Index 4 is Chats: reached from Invitations, with no item of its own.
        final tabs = [
          const HomeTab(),
          const InvitationsTab(),
          AboutMeView(onBack: () => context.read<NavBloc>().add(TabSelected(0))),
          const ProfileTab(),
          const ChatsView(),
        ];
        return PopScope(
          canPop: index != 4,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) context.read<NavBloc>().add(TabSelected(1));
          },
          child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Offstage(
                    offstage: i != index,
                    child: TickerMode(
                      enabled: i == index,
                      child: AnimatedOpacity(opacity: i == index ? 1 : 0, duration: const Duration(milliseconds: 280), child: tabs[i]),
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: _NavBar(index),
        ),
        );
      },
    ),
  );
}

class _NavBar extends StatelessWidget {
  const _NavBar(this.index);
  final int index;

  static const _items = [
    ('Discover', Icons.search_rounded),
    ('Invitations', Icons.mail_outline_rounded),
    ('About Me', Icons.person_outline_rounded),
    ('Profile', Icons.account_circle_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final invites = context.watch<InvitationBloc>().state;
    final unread = context.watch<ChatBloc>().state.unread;
    final mine = invites.visibleTo(me.id, context.watch<SettingsBloc>().state.blocked);
    final waiting = mine.where((i) => i.toId == me.id && i.status == InviteStatus.pending && !i.expired).length;
    final chats = mine.where((i) => i.status == InviteStatus.accepted).fold(0, (sum, i) => sum + (unread[i.key] ?? 0));
    final badges = [0, waiting + chats, 0, 0];

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppGradients.glass,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: roseEdge(.3))),
        boxShadow: softShadow(.2),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Stack(
            children: [
              // The underline glow slides between items.
              AnimatedAlign(
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                alignment: Alignment(-1 + (index.clamp(0, 3)) * 2 / 3, 1),
                child: FractionallySizedBox(
                  widthFactor: 1 / _items.length,
                  child: Center(
                    heightFactor: 1,
                    child: AnimatedOpacity(
                      opacity: index < _items.length ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: Container(
                        width: 46,
                        height: 3,
                        margin: const EdgeInsets.only(bottom: 3),
                        decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(3), boxShadow: roseGlow(.9)),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, (label, icon)) in _items.indexed)
                    Expanded(
                      child: Semantics(
                        key: ValueKey('tab-$label'),
                        button: true,
                        selected: i == index,
                        label: i == _items.length - 1 ? label : null,
                        child: Pressable(
                          scale: .9,
                          onTap: () => context.read<NavBloc>().add(TabSelected(i)),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: i == _items.length - 1
                                ? [Avatar(me.photo, size: i == index ? 40 : 36, label: me.name, ring: true)]
                                : [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        AnimatedScale(
                                          scale: i == index ? 1.12 : 1,
                                          duration: const Duration(milliseconds: 280),
                                          curve: Curves.easeOutBack,
                                          child: Icon(i == index && i == 2 ? Icons.person_rounded : icon, size: 27, color: i == index ? AppColors.gold : AppColors.text),
                                        ),
                                        Positioned(right: -9, top: -5, child: CountBadge(badges[i])),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      label,
                                      maxLines: 1,
                                      textScaler: TextScaler.noScaling,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                                        color: i == index ? AppColors.gold : AppColors.text,
                                      ),
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
