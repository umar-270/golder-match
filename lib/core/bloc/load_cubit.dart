import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../errors.dart';

enum LoadStatus { loading, ready, failed }

class Loadable<T> extends Equatable {
  const Loadable({this.status = LoadStatus.loading, this.data, this.error});
  final LoadStatus status;
  final T? data;
  final String? error;

  bool get loading => status == LoadStatus.loading;
  bool get failed => status == LoadStatus.failed;

  @override
  List<Object?> get props => [status, data, error];
}

/// Base for anything read from a repository: load, refresh, retry and change.
abstract class LoadCubit<T> extends Cubit<Loadable<T>> {
  LoadCubit() : super(Loadable<T>());

  Future<T> fetch();

  int _request = 0;

  /// [silent] keeps the current content on screen while reading again.
  Future<void> load({bool silent = false}) async {
    final request = ++_request;
    if (!silent || state.data == null) emit(Loadable<T>(data: state.data));
    try {
      final data = await fetch();
      if (isClosed || request != _request) return;
      emit(Loadable<T>(status: LoadStatus.ready, data: data));
    } catch (e) {
      if (isClosed || request != _request) return;
      emit(Loadable<T>(status: LoadStatus.failed, data: state.data, error: errorText(e)));
    }
  }

  /// Runs a change and reloads. Returns the message to show if it failed.
  Future<String?> mutate(Future<void> Function() change) async {
    try {
      await change();
    } catch (e) {
      return errorText(e);
    }
    if (!isClosed) await load(silent: true);
    return null;
  }
}
