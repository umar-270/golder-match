import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/load_cubit.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

/// Placeholder rows that shimmer while a list loads.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.height = 92, this.count = 5});
  final double height;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: Shimmer(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        itemCount: count,
        itemBuilder: (_, _) => Container(
          height: height,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(22)),
        ),
      ),
    ),
  );
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.wifi_off_rounded, title: 'Something went wrong', message: message, action: 'Try again', onAction: onRetry);
}

/// Loading, error with retry, empty and pull-to-refresh around anything a [LoadCubit] reads.
class AsyncView<C extends LoadCubit<T>, T> extends StatelessWidget {
  const AsyncView({super.key, required this.builder, this.isEmpty, this.empty, this.skeleton = const ListSkeleton()});

  /// Must return a scrollable with [AlwaysScrollableScrollPhysics].
  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final Widget skeleton;

  Widget _fill(Widget child) => LayoutBuilder(
    builder: (_, box) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(constraints: BoxConstraints(minHeight: box.maxHeight), child: Center(child: child)),
    ),
  );

  @override
  Widget build(BuildContext context) => BlocBuilder<C, Loadable<T>>(
    builder: (context, state) {
      final data = state.data;
      // Content already on screen stays there while it is read again.
      if (data == null) {
        return state.failed ? _fill(ErrorRetry(message: state.error!, onRetry: () => context.read<C>().load())) : skeleton;
      }
      return RefreshIndicator(
        color: AppColors.peach,
        onRefresh: () async {
          await context.read<C>().load(silent: true);
          final after = context.mounted ? context.read<C>().state : null;
          if (context.mounted && (after?.failed ?? false)) showToast(context, after!.error!, icon: Icons.wifi_off_rounded);
        },
        child: empty != null && (isEmpty?.call(data) ?? false) ? _fill(empty!) : builder(context, data),
      );
    },
  );
}
