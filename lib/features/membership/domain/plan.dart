class Plan {
  const Plan({
    required this.id,
    required this.title,
    required this.price,
    required this.period,
    required this.monthly,
    required this.benefits,
    this.popular = false,
  });
  final String id, title, price, period, monthly;
  final List<String> benefits;
  final bool popular;
}

abstract class PlanRepository {
  List<Plan> plans();
}
