import 'package:equatable/equatable.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/errors.dart';
import '../domain/membership_repository.dart';
import '../domain/plan.dart';

const kPaymentMethods = ['Card', 'JazzCash', 'Easypaisa', 'UPI', 'Apple Pay'];

class MembershipData extends Equatable {
  const MembershipData({required this.plans, required this.selected, this.current, this.method = 'Card', this.busy = false});
  final List<Plan> plans;
  final String selected, method;
  final Membership? current;
  final bool busy;

  bool get isMember => current != null;
  Plan get plan => plans.firstWhere((p) => p.id == selected, orElse: () => plans.first);
  Plan? get activePlan => plans.where((p) => p.id == current?.planId).firstOrNull;

  MembershipData copyWith({String? selected, String? method, bool? busy}) => MembershipData(
    plans: plans,
    current: current,
    selected: selected ?? this.selected,
    method: method ?? this.method,
    busy: busy ?? this.busy,
  );

  @override
  List<Object?> get props => [plans, selected, method, current, busy];
}

class MembershipCubit extends LoadCubit<MembershipData> {
  MembershipCubit(this.repo);
  final MembershipRepository repo;

  @override
  Future<MembershipData> fetch() async {
    final plans = await repo.plans();
    final current = await repo.current();
    final popular = plans.where((p) => p.popular).firstOrNull ?? plans.first;
    return MembershipData(plans: plans, current: current, selected: state.data?.selected ?? popular.id);
  }

  void _set(MembershipData data) => emit(Loadable(status: LoadStatus.ready, data: data));

  void select(String id) => _set(state.data!.copyWith(selected: id));
  void payWith(String method) => _set(state.data!.copyWith(method: method));

  /// The checkout address, or a message explaining why there is none.
  Future<({Uri? url, String? error})> checkout() async {
    final data = state.data!;
    _set(data.copyWith(busy: true));
    try {
      return (url: await repo.checkout(data.selected, data.method), error: null);
    } catch (e) {
      return (url: null, error: errorText(e));
    } finally {
      if (!isClosed) _set(state.data!.copyWith(busy: false));
    }
  }

  /// Whether a purchase was found.
  Future<bool> restore() async {
    try {
      final found = await repo.restore();
      await load(silent: true);
      return found != null;
    } catch (_) {
      return false;
    }
  }
}
