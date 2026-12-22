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
    required this.gender,
    this.name = '',
    this.age = 18,
    this.birthDate,
    this.city = '',
    this.latitude,
    this.longitude,
    this.profession = '',
    this.education = '',
    this.heightCm = 170,
    this.maritalStatus = '',
    this.about = '',
    this.interests = const [],
    this.photos = const [],
    this.lookingFor = const [],
    this.traits = const {},
    this.verification = Verification.none,
    this.online = false,
    this.telegram,
    this.distanceKm,
  });

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    id: j['id'] as String,
    gender: Gender.values.byName(j['gender'] as String),
    name: j['name'] as String? ?? '',
    age: j['age'] as int? ?? 18,
    birthDate: j['birth_date'] == null ? null : DateTime.parse(j['birth_date'] as String),
    city: j['city'] as String? ?? '',
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
    profession: j['profession'] as String? ?? '',
    education: j['education'] as String? ?? '',
    heightCm: j['height_cm'] as int? ?? 170,
    maritalStatus: j['marital_status'] as String? ?? '',
    about: j['about'] as String? ?? '',
    interests: _strings(j['interests']),
    photos: _strings(j['photos']),
    lookingFor: _strings(j['looking_for']),
    traits: {for (final e in (j['traits'] as Map? ?? const {}).entries) e.key as String: _strings(e.value)},
    verification: Verification.values.byName(j['verification_status'] as String? ?? 'none'),
    online: j['is_online'] as bool? ?? false,
    telegram: j['telegram_username'] as String?,
    distanceKm: (j['distance_km'] as num?)?.toDouble(),
  );

  static List<String> _strings(Object? v) => [for (final s in v as List? ?? const []) s as String];

  final String id, name, city, profession, education, maritalStatus, about;
  final Gender gender;
  final int age, heightCm;
  final DateTime? birthDate;
  final double? latitude, longitude;
  final List<String> interests, photos, lookingFor;

  /// Optional details such as body type or languages, keyed by category.
  final Map<String, List<String>> traits;
  final Verification verification;
  final bool online;
  final String? telegram;

  /// From the viewer, when the server worked it out. Others' positions stay private.
  final double? distanceKm;

  String get photo => photos.isEmpty ? '' : photos.first;
  String get firstName => name.split(' ').first;

  /// Empty when another member did not give it (0).
  String get height => heightCm == 0 ? '' : '$heightCm cm';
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
      maritalStatus.isNotEmpty,
      about.trim().length >= 10,
      interests.length >= 3,
      lookingFor.isNotEmpty,
      verified,
    ];
    return checks.where((c) => c).length / checks.length;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'gender': gender.name,
    'name': name,
    'age': age,
    'birth_date': birthDate?.toIso8601String().split('T').first,
    'city': city,
    'latitude': latitude,
    'longitude': longitude,
    'profession': profession,
    'education': education,
    'height_cm': heightCm,
    'marital_status': maritalStatus,
    'about': about,
    'interests': interests,
    'photos': photos,
    'looking_for': lookingFor,
    'traits': traits,
    'verification_status': verification.name,
    'is_online': online,
    'telegram_username': telegram,
    'distance_km': distanceKm,
  };

  Profile copyWith({
    Gender? gender,
    String? name,
    int? age,
    DateTime? birthDate,
    String? city,
    double? latitude,
    double? longitude,
    String? profession,
    String? education,
    int? heightCm,
    String? maritalStatus,
    String? about,
    List<String>? interests,
    List<String>? photos,
    List<String>? lookingFor,
    Map<String, List<String>>? traits,
    Verification? verification,
    String? Function()? telegram,
  }) => Profile(
    id: id,
    online: online,
    distanceKm: distanceKm,
    gender: gender ?? this.gender,
    name: name ?? this.name,
    age: age ?? this.age,
    birthDate: birthDate ?? this.birthDate,
    city: city ?? this.city,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    profession: profession ?? this.profession,
    education: education ?? this.education,
    heightCm: heightCm ?? this.heightCm,
    maritalStatus: maritalStatus ?? this.maritalStatus,
    about: about ?? this.about,
    interests: interests ?? this.interests,
    photos: photos ?? this.photos,
    lookingFor: lookingFor ?? this.lookingFor,
    traits: traits ?? this.traits,
    verification: verification ?? this.verification,
    telegram: telegram == null ? this.telegram : telegram(),
  );

  @override
  List<Object?> get props => [
    id, gender, name, age, birthDate, city, latitude, longitude, profession, education, heightCm, maritalStatus, about,
    interests, photos, lookingFor, traits, verification, online, telegram, distanceKm,
  ];
}

class ProfileFilter extends Equatable {
  const ProfileFilter({this.minAge = 18, this.maxAge = 50, this.city, this.education, this.profession, this.verifiedOnly = false});
  final int minAge, maxAge;
  final String? city, education, profession;
  final bool verifiedOnly;

  bool get isActive => this != const ProfileFilter();

  Map<String, String> toQuery() => {
    'min_age': '$minAge',
    'max_age': '$maxAge',
    'city': ?city,
    'education': ?education,
    'profession': ?profession,
    if (verifiedOnly) 'verified_only': 'true',
  };

  bool matches(Profile p, String query) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty && !'${p.name} ${p.city} ${p.profession} ${p.interests.join(' ')}'.toLowerCase().contains(q)) return false;
    if (!isActive) return true;
    return p.age >= minAge &&
        // The slider ends at 50, which stands for 50 and over.
        (maxAge >= 50 || p.age <= maxAge) &&
        (city == null || p.city.toLowerCase() == city!.toLowerCase()) &&
        (education == null || p.education == education) &&
        (profession == null || p.profession == profession) &&
        (!verifiedOnly || p.verified);
  }

  @override
  List<Object?> get props => [minAge, maxAge, city, education, profession, verifiedOnly];
}
