import 'package:flutter_bloc/flutter_bloc.dart';

class ShortlistToggled {
  ShortlistToggled(this.id);
  final String id;
}

class ShortlistBloc extends Bloc<ShortlistToggled, Set<String>> {
  ShortlistBloc() : super(const {'w3', 'w9', 'm5'}) {
    on<ShortlistToggled>((e, emit) => emit(state.contains(e.id) ? ({...state}..remove(e.id)) : {...state, e.id}));
  }
}
