import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../domain/settings.dart';

class SettingsCubit extends Cubit<Settings> {
  SettingsCubit(this.repo) : super(const Settings()) {
    load();
  }
  final SettingsRepository repo;

  Future<void> load() async {
    try {
      final settings = await repo.load();
      if (!isClosed) emit(settings);
    } catch (_) {
      // Defaults stay until the next visit.
    }
  }

  /// Shows the change at once and takes it back if it cannot be saved.
  Future<String?> change(Settings next) async {
    final before = state;
    emit(next);
    try {
      await repo.save(next);
      return null;
    } catch (e) {
      if (!isClosed) emit(before);
      return errorText(e);
    }
  }
}
