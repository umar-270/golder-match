import '../domain/plan.dart';

class DummyPlanRepository implements PlanRepository {
  @override
  List<Plan> plans() => const [
    Plan(
      id: 'monthly',
      title: 'Monthly',
      price: '\$19.99',
      period: '/ month',
      monthly: 'Billed every month',
      benefits: ['Unlimited invitations', 'Chat after acceptance', 'See who viewed you'],
    ),
    Plan(
      id: 'quarterly',
      title: 'Quarterly',
      price: '\$44.99',
      period: '/ 3 months',
      monthly: 'About \$15 a month',
      popular: true,
      benefits: ['Unlimited invitations', 'Chat after acceptance', 'See who viewed you', 'Priority in her inbox', 'Advanced filters'],
    ),
    Plan(
      id: 'yearly',
      title: 'Yearly',
      price: '\$119.99',
      period: '/ year',
      monthly: 'About \$10 a month',
      benefits: ['Everything in Quarterly', 'Profile spotlight every week', 'Dedicated matchmaker support', 'Verified priority review'],
    ),
  ];
}
