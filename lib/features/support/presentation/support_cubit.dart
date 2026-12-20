import '../../../core/bloc/load_cubit.dart';
import '../domain/support_repository.dart';

class SupportCubit extends LoadCubit<List<SupportMessage>> {
  SupportCubit(this.repo);
  final SupportRepository repo;

  @override
  Future<List<SupportMessage>> fetch() => repo.messages();

  Future<String?> send(String text) => mutate(() => repo.send(text.trim()));
}
