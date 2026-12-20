import '../../profiles/domain/profile.dart';

abstract class ShortlistRepository {
  Future<List<Profile>> list();
  Future<void> add(String userId);
  Future<void> remove(String userId);
}
