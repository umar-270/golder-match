import 'package:equatable/equatable.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/domain/profile_repository.dart';

class DiscoverData extends Equatable {
  const DiscoverData(this.people, this.filter, this.query);
  final List<Profile> people;
  final ProfileFilter filter;
  final String query;

  @override
  List<Object?> get props => [people, filter, query];
}

class DiscoverCubit extends LoadCubit<DiscoverData> {
  DiscoverCubit(this.repo);
  final ProfileRepository repo;
  ProfileFilter filter = const ProfileFilter();
  String query = '';

  @override
  Future<DiscoverData> fetch() async {
    final f = filter, q = query;
    return DiscoverData(await repo.discover(filter: f, query: q), f, q);
  }

  Future<void> search(String value) {
    query = value;
    return load(silent: true);
  }

  Future<void> apply(ProfileFilter value) {
    filter = value;
    return load(silent: true);
  }

  Future<void> reset() {
    query = '';
    return apply(const ProfileFilter());
  }
}
