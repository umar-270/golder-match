import 'package:equatable/equatable.dart';

/// Which members someone is matched with follows from this.
enum Gender {
  male,
  female,
  lgbtq;

  Gender get seeks => switch (this) { male => female, female => male, lgbtq => lgbtq };

  /// Men send, women receive, LGBTQ+ members do both.
  bool get canInvite => this != female;
}

enum Verification { none, pending, verified }

class Profile extends Equatable {
  const Profile({
    required this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.city,
    required this.profession,
    required this.education,
    required this.height,
    required this.maritalStatus,
    required this.about,
    required this.interests,
    required this.photos,
    this.verification = Verification.verified,
    this.online = false,
    this.lookingFor = const [],
    this.traits = const {},
  });

  final String id, name, city, profession, education, height, maritalStatus, about;
  final int age;
  final Gender gender;
  final List<String> interests, photos, lookingFor;

  /// Optional details such as body type or languages, keyed by category.
  final Map<String, List<String>> traits;
  final Verification verification;
  final bool online;

  String get photo => photos.isEmpty ? '' : photos.first;
  String get firstName => name.split(' ').first;
  bool get verified => verification == Verification.verified;

  /// Profile strength, 0..1.
  double get completion {
    final checks = [
      name.trim().isNotEmpty,
      photos.isNotEmpty,
      photos.length >= 3,
      city.isNotEmpty,
      profession.isNotEmpty,
      education.isNotEmpty,
      height.isNotEmpty,
      maritalStatus.isNotEmpty,
      about.trim().length >= 10,
      interests.length >= 3,
      lookingFor.isNotEmpty,
      verified,
    ];
    return checks.where((c) => c).length / checks.length;
  }

  Profile copyWith({
    String? name,
    int? age,
    String? city,
    String? profession,
    String? education,
    String? height,
    
    String? maritalStatus,
    String? about,
    List<String>? interests,
    List<String>? photos,
    Verification? verification,
    List<String>? lookingFor,
    Map<String, List<String>>? traits,
  }) => Profile(
    id: id,
    gender: gender,
    online: online,
    name: name ?? this.name,
    age: age ?? this.age,
    city: city ?? this.city,
    profession: profession ?? this.profession,
    education: education ?? this.education,
    height: height ?? this.height,
    maritalStatus: maritalStatus ?? this.maritalStatus,
    about: about ?? this.about,
    interests: interests ?? this.interests,
    photos: photos ?? this.photos,
    verification: verification ?? this.verification,
    lookingFor: lookingFor ?? this.lookingFor,
    traits: traits ?? this.traits,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    age,
    gender,
    city,
    profession,
    education,
    height,
    maritalStatus,
    about,
    interests,
    photos,
    verification,
    online,
    lookingFor,
    traits,
  ];
}

class ProfileFilter extends Equatable {
  const ProfileFilter({this.minAge = 18, this.maxAge = 50, this.city, this.education, this.profession, this.verifiedOnly = false});
  final int minAge, maxAge;
  final String? city, education, profession;
  final bool verifiedOnly;

  bool get isActive => this != const ProfileFilter();

  bool matches(Profile p, String query) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty && !'${p.name} ${p.city} ${p.profession} ${p.interests.join(' ')}'.toLowerCase().contains(q)) return false;
    return p.age >= minAge &&
        p.age <= maxAge &&
        (city == null || p.city == city) &&
        (education == null || p.education == education) &&
        (profession == null || p.profession == profession) &&
        (!verifiedOnly || p.verified);
  }

  @override
  List<Object?> get props => [minAge, maxAge, city, education, profession, verifiedOnly];
}

abstract class ProfileRepository {
  Future<List<Profile>> fetchAll();
  Profile byId(String id);
  Profile me(Gender gender);
}
