import '../../../core/bloc/load_cubit.dart';
import '../domain/app_notification.dart';
import '../domain/notification_repository.dart';

class NotificationsCubit extends LoadCubit<List<AppNotification>> {
  NotificationsCubit(this.repo);
  final NotificationRepository repo;

  @override
  Future<List<AppNotification>> fetch() => repo.list();

  int get unread => state.data?.where((n) => !n.read).length ?? 0;

  Future<String?> markAllRead() => mutate(repo.markAllRead);
}
