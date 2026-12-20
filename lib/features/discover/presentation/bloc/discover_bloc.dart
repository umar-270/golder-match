import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../profiles/domain/profile.dart';

sealed class DiscoverEvent {}

class DiscoverLoaded extends DiscoverEvent {}

class DiscoverRefreshed extends DiscoverEvent {}

class QueryChanged extends DiscoverEvent {
  QueryChanged(this.query);
  final String query;
}

class FilterApplied extends DiscoverEvent {
  FilterApplied(this.filter);
  final ProfileFilter filter;
}

class LayoutToggled extends DiscoverEvent {}

class DiscoverState extends Equatable {
  const DiscoverState({
    this.loading = true,
    this.all = const [],
    this.query = '',
    this.filter = const ProfileFilter(),
    this.grid = false,
    this.failed = false,
  });
  final bool loading, grid, failed;
  final List<Profile> all;
  final String query;
  final ProfileFilter filter;

  /// Members this viewer is matched with that pass search and filters and are not blocked.
  List<Profile> visible(Gender viewer, Set<String> blocked, [ProfileFilter? override, Set<String>? only]) => [
    for (final p in all)
      if (p.gender == viewer.seeks && !blocked.contains(p.id) && (only == null || only.contains(p.id)) && (override ?? filter).matches(p, query))
        p,
  ];

  DiscoverState copyWith({bool? loading, List<Profile>? all, String? query, ProfileFilter? filter, bool? grid, bool? failed}) =>
      DiscoverState(
        loading: loading ?? this.loading,
        all: all ?? this.all,
        query: query ?? this.query,
        filter: filter ?? this.filter,
        grid: grid ?? this.grid,
        failed: failed ?? this.failed,
      );

  @override
  List<Object?> get props => [loading, all, query, filter, grid, failed];
}

class DiscoverBloc extends Bloc<DiscoverEvent, DiscoverState> {
  DiscoverBloc(ProfileRepository repo) : super(const DiscoverState()) {
    Future<void> load(Emitter<DiscoverState> emit) async {
      try {
        final all = await repo.fetchAll();
        emit(state.copyWith(all: all, loading: false, failed: false));
      } catch (_) {
        emit(state.copyWith(loading: false, failed: true));
      }
    }

    on<DiscoverLoaded>((e, emit) => load(emit));
    on<DiscoverRefreshed>((e, emit) {
      emit(state.copyWith(loading: true, failed: false));
      return load(emit);
    });
    on<QueryChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<FilterApplied>((e, emit) => emit(state.copyWith(filter: e.filter)));
    on<LayoutToggled>((e, emit) => emit(state.copyWith(grid: !state.grid)));
  }
}
