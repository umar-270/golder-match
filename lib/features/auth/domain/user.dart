import 'package:equatable/equatable.dart';

class User extends Equatable {
  const User({required this.id, this.email, this.phone, required this.createdAt});

  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'] as String,
    email: j['email'] as String?,
    phone: j['phone'] as String?,
    createdAt: DateTime.parse(j['created_at'] as String),
  );

  final String id;
  final String? email, phone;
  final DateTime createdAt;

  String get identifier => email ?? phone ?? '';

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'phone': phone, 'created_at': createdAt.toIso8601String()};

  @override
  List<Object?> get props => [id, email, phone, createdAt];
}
