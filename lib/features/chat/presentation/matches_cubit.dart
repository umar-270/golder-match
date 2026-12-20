import '../../../core/bloc/load_cubit.dart';
import '../domain/chat_repository.dart';
import '../domain/match.dart';

class MatchesCubit extends LoadCubit<List<Match>> {
  MatchesCubit(this.repo);
  final ChatRepository repo;

  @override
  Future<List<Match>> fetch() => repo.matches();

  int get unread => state.data?.fold<int>(0, (sum, m) => sum + m.unreadCount) ?? 0;

  Future<String?> requestContact(String matchId, String channel) => mutate(() => repo.requestContact(matchId, channel));
}
