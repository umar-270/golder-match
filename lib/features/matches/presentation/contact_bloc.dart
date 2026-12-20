import 'package:flutter_bloc/flutter_bloc.dart';

class ContactRequested {
  ContactRequested(this.key);
  final String key;
}

/// Contact requests by key; true once the other person has agreed (simulated).
class ContactBloc extends Bloc<ContactRequested, Map<String, bool>> {
  ContactBloc() : super(const {}) {
    on<ContactRequested>((e, emit) async {
      if (state.containsKey(e.key)) return;
      emit({...state, e.key: false});
      await Future<void>.delayed(const Duration(seconds: 2));
      emit({...state, e.key: true});
    });
  }
}
