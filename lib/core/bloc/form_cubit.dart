import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../errors.dart';

class FormData extends Equatable {
  const FormData({this.values = const {}, this.busy = false, this.error});
  final Map<String, String> values;
  final bool busy;
  final String? error;

  String operator [](String field) => values[field] ?? '';

  @override
  List<Object?> get props => [values, busy, error];
}

/// What is typed into a form and how sending it is going.
class FormCubit extends Cubit<FormData> {
  FormCubit([Map<String, String> initial = const {}]) : super(FormData(values: initial));

  void set(String field, String value) => emit(FormData(values: {...state.values, field: value}, busy: state.busy));

  /// Shows an error from outside [submit], or clears it.
  void showError(Object? error) =>
      emit(FormData(values: state.values, busy: state.busy, error: error == null ? null : errorText(error)));

  /// Returns the error, so a caller can react to its code.
  Future<Object?> submit(Future<void> Function() action) async {
    if (state.busy) return null;
    emit(FormData(values: state.values, busy: true));
    try {
      await action();
    } catch (e) {
      if (!isClosed) emit(FormData(values: state.values, error: errorText(e)));
      return e;
    }
    if (!isClosed) emit(FormData(values: state.values));
    return null;
  }
}
