import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/app_notification.dart';

sealed class NotificationEvent {}

class NotificationAdded extends NotificationEvent {
  NotificationAdded(this.notification);
  final AppNotification notification;
}

class NotificationsRead extends NotificationEvent {
  NotificationsRead({required this.male});
  final bool male;
}

class NotificationBloc extends Bloc<NotificationEvent, List<AppNotification>> {
  NotificationBloc(NotificationRepository repo) : super(repo.seed()) {
    on<NotificationAdded>((e, emit) => emit([e.notification, ...state]));
    on<NotificationsRead>((e, emit) => emit([for (final n in state) (e.male ? n.forMen : n.forWomen) ? n.asRead() : n]));
  }
}
