import 'package:equatable/equatable.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/errors.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/domain/profile_repository.dart';

class DiscoverData extends Equatable {
  const DiscoverData(this.people, this.filter, this.query, {this.total = 0, this.hasMore = false, this.moreError});

  /// Loaded members that pass the search and filters.
  final List<Profile> people;
  final ProfileFilter filter;
  final String query;

  /// Members to browse. While searching, only those found so far.
  final int total;
  final bool hasMore;

  /// Set when the next page could not be loaded.
  final String? moreError;

  @override
  List<Object?> get props => [people, filter, query, total, hasMore, moreError];
}

/// The home feed, loaded page by page.
///
/// The server cannot search, so search and filters apply to the pages loaded here,
/// and more pages are read until enough members match.
class DiscoverCubit extends LoadCubit<DiscoverData> {
  DiscoverCubit(this.repo);
  final ProfileRepository repo;
  ProfileFilter filter = const ProfileFilter();
  String query = '';

  static const _enough = 12;

  /// Most pages read for one action, so a rare search does not read the whole server.
  static const _maxPages = 5;

  List<Profile> _all = const [];
  int _page = 0, _total = 0;
  bool _hasMore = false;

  /// Grows with each reload, so a page that arrives afterwards is dropped.
  int _generation = 0;
  Future<void>? _more;

  List<Profile> _matching(List<Profile> all) => [for (final p in all) if (filter.matches(p, query)) p];

  DiscoverData _data([String? moreError]) {
    final people = _matching(_all);
    final narrowed = filter.isActive || query.trim().isNotEmpty;
    return DiscoverData(people, filter, query, total: narrowed ? people.length : _total, hasMore: _hasMore, moreError: moreError);
  }

  @override
  Future<DiscoverData> fetch() async {
    final generation = ++_generation;
    _more = null;
    final first = await repo.discover();
    if (generation == _generation) {
      // Pages asked for during the reload belong to the old list.
      final current = ++_generation;
      _all = first.people;
      _page = 1;
      _total = first.total;
      _hasMore = first.hasMore;
      _more = null;
      if (_matching(_all).length < _enough) {
        try {
          await _fill(current);
        } catch (e) {
          return _data(errorText(e));
        }
      }
    }
    return _data();
  }

  /// Reads pages until enough new members match. Stops quietly if a reload took over.
  Future<void> _fill(int generation, {int beyond = 0}) async {
    for (var i = 0; i < _maxPages && _hasMore && _matching(_all).length < beyond + _enough; i++) {
      final next = await repo.discover(page: _page + 1);
      if (generation != _generation) return;
      final known = {for (final p in _all) p.id};
      // Members move between pages when someone new joins.
      _all = [..._all, ...next.people.where((p) => !known.contains(p.id))];
      _page++;
      _total = next.total;
      _hasMore = next.hasMore;
    }
  }

  /// Loads the next page. Calls made meanwhile share it.
  Future<void> loadMore() => _more ??= _loadMore();

  Future<void> _loadMore() async {
    final generation = _generation;
    String? error;
    try {
      if (!_hasMore || state.data == null) return;
      await _fill(generation, beyond: _matching(_all).length);
    } catch (e) {
      error = errorText(e);
    } finally {
      if (generation == _generation) _more = null;
    }
    if (!isClosed && generation == _generation) emit(Loadable(status: LoadStatus.ready, data: _data(error)));
  }

  /// Shows what is loaded at once, then looks further if that is too little.
  Future<void> _narrow() async {
    if (state.data == null) return;
    emit(Loadable(status: LoadStatus.ready, data: _data()));
    if (_matching(_all).length >= _enough) return;
    await _more;
    if (!isClosed) await loadMore();
  }

  Future<void> search(String value) {
    query = value;
    return _narrow();
  }

  Future<void> apply(ProfileFilter value) {
    filter = value;
    return _narrow();
  }

  Future<void> reset() {
    query = '';
    return apply(const ProfileFilter());
  }
}
