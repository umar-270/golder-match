import '../../../core/bloc/load_cubit.dart';
import '../../profiles/domain/profile.dart';
import '../domain/shortlist_repository.dart';

class ShortlistCubit extends LoadCubit<List<Profile>> {
  ShortlistCubit(this.repo);
  final ShortlistRepository repo;

  @override
  Future<List<Profile>> fetch() => repo.list();

  bool contains(String id) => state.data?.any((p) => p.id == id) ?? false;

  Future<String?> toggle(String id) => mutate(() => contains(id) ? repo.remove(id) : repo.add(id));
}
