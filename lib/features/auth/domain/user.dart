import 'package:equatable/equatable.dart';

class User extends Equatable {
  const User({required this.id, this.email, this.phone});

  /// The server's id is a number; the app keeps every id as text.
  factory User.fromJson(Map<String, dynamic> j) => User(id: '${j['id']}', email: j['email'] as String?, phone: j['phone'] as String?);

  final String id;
  final String? email, phone;

  String get identifier => email ?? phone ?? '';

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'phone': phone};

  @override
  List<Object?> get props => [id, email, phone];
}
