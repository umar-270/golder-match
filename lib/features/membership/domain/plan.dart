import 'package:equatable/equatable.dart';

class Plan extends Equatable {
  const Plan({
    required this.id,
    required this.title,
    required this.priceCents,
    required this.currency,
    required this.intervalMonths,
    required this.benefits,
    this.popular = false,
  });

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
    id: j['id'] as String,
    title: j['title'] as String,
    priceCents: j['price_cents'] as int,
    currency: j['currency'] as String,
    intervalMonths: j['interval_months'] as int,
    benefits: [for (final b in j['benefits'] as List) b as String],
    popular: j['is_popular'] as bool? ?? false,
  );

  final String id, title, currency;
  final int priceCents, intervalMonths;
  final List<String> benefits;
  final bool popular;

  String get price => '${currency == 'USD' ? '\$' : '$currency '}${(priceCents / 100).toStringAsFixed(2)}';
  String get period => intervalMonths == 1 ? '/ month' : intervalMonths == 12 ? '/ year' : '/ $intervalMonths months';
  String get billing => intervalMonths == 1
      ? 'Billed every month'
      : 'About ${currency == 'USD' ? '\$' : '$currency '}${(priceCents / 100 / intervalMonths).round()} a month';

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'price_cents': priceCents,
    'currency': currency,
    'interval_months': intervalMonths,
    'benefits': benefits,
    'is_popular': popular,
  };

  @override
  List<Object?> get props => [id, title, priceCents, currency, intervalMonths, benefits, popular];
}

/// The member's paid plan, as the server reports it.
class Membership extends Equatable {
  const Membership({required this.planId, required this.renewsAt});

  factory Membership.fromJson(Map<String, dynamic> j) =>
      Membership(planId: j['plan_id'] as String, renewsAt: DateTime.parse(j['renews_at'] as String));

  final String planId;
  final DateTime renewsAt;

  Map<String, dynamic> toJson() => {'plan_id': planId, 'renews_at': renewsAt.toUtc().toIso8601String()};

  @override
  List<Object?> get props => [planId, renewsAt];
}
