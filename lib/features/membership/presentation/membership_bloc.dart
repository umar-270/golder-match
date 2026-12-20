import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/plan.dart';

sealed class MembershipEvent {}

class PlanSelected extends MembershipEvent {
  PlanSelected(this.id);
  final String id;
}

class PaymentMethodSelected extends MembershipEvent {
  PaymentMethodSelected(this.method);
  final String method;
}

class UpgradeRequested extends MembershipEvent {}

class MembershipState extends Equatable {
  const MembershipState({required this.plans, this.selected = 'quarterly', this.active, this.method = 'Card', this.processing = false});
  final List<Plan> plans;
  final String selected, method;
  final String? active;
  final bool processing;

  bool get isMember => active != null;
  Plan? get activePlan => plans.where((p) => p.id == active).firstOrNull;

  MembershipState copyWith({String? selected, String? active, String? method, bool? processing}) => MembershipState(
    plans: plans,
    selected: selected ?? this.selected,
    active: active ?? this.active,
    method: method ?? this.method,
    processing: processing ?? this.processing,
  );

  @override
  List<Object?> get props => [selected, active, method, processing];
}

class MembershipBloc extends Bloc<MembershipEvent, MembershipState> {
  MembershipBloc(PlanRepository repo) : super(MembershipState(plans: repo.plans())) {
    on<PlanSelected>((e, emit) => emit(state.copyWith(selected: e.id)));
    on<PaymentMethodSelected>((e, emit) => emit(state.copyWith(method: e.method)));
    on<UpgradeRequested>((e, emit) async {
      if (state.processing) return;
      emit(state.copyWith(processing: true));
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      emit(state.copyWith(processing: false, active: state.selected));
    });
  }
}
