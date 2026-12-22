import 'dart:convert';

import '../../../core/validation/validators.dart';
import '../domain/profile.dart';

/// App labels and the values the server stores for them.
const _genders = {Gender.male: 'male', Gender.female: 'female', Gender.lgbtq: 'other'};

const _professions = {
  'Lecturer': 'professor',
  'Marketing Lead': 'marketing_professional',
  'Chef': 'chef_cook',
};
const _marital = {'Never married': 'single'};
const _traits = {
  'Body type': ('body_type', {'Big & beautiful': 'big_and_beautiful'}),
  'Appearance': ('appearance', null),
  'English level': ('english_level', <String, String>{}),
  'Race / ethnicity': ('race_ethnicity', null),
  'Smoking': ('smoking', <String, String>{}),
  'Kids': (
    'kids',
    {
      'Have, want more': 'have_and_want_more',
      "Have, don't want more": 'have_and_dont_want_more',
      "Don't have, want": 'dont_have_but_want',
      "Don't have, don't want": 'dont_have_and_dont_want',
    },
  ),
};

/// `Data Analyst` to `data_analyst`, unless [special] says otherwise.
String _toKey(String label, Map<String, String> special) => special[label] ?? label.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');

String _toLabel(String key, Map<String, String> special, {bool titleCase = false}) {
  for (final e in special.entries) {
    if (e.value == key) return e.key;
  }
  final words = key.split('_').where((w) => w.isNotEmpty).toList();
  return [for (final (i, w) in words.indexed) i == 0 || titleCase ? '${w[0].toUpperCase()}${w.substring(1)}' : w].join(' ');
}

/// `long_term_relationship` is the only goal whose label has a hyphen.
const _goals = {'Long-term relationship': 'long_term_relationship'};

/// Form fields for `/api/profile/create` and `/update`. An empty value clears the field.
/// The server has no education, net worth or Telegram field.
Map<String, String> profileToForm(Profile p) => {
  'full_name': p.name,
  'dob': p.birthDate?.toIso8601String().split('T').first ?? '',
  'gender': _genders[p.gender]!,
  'bio': p.about,
  'location': p.city,
  if (p.latitude != null && p.longitude != null) ...{'latitude': '${p.latitude}', 'longitude': '${p.longitude}'},
  'occupation': p.profession.isEmpty ? '' : _toKey(p.profession, _professions),
  'relationship_status': p.maritalStatus.isEmpty ? '' : _toKey(p.maritalStatus, _marital),
  // Metres: the column holds at most 99.99.
  'height': (p.heightCm / 100).toStringAsFixed(2),
  'looking_for': p.lookingFor.isEmpty ? '' : _toKey(p.lookingFor.first, _goals),
  'languages': switch (p.traits['Languages'] ?? const <String>[]) { [] => '', final all => jsonEncode(all) },
  for (final MapEntry(key: name, value: (field, special)) in _traits.entries)
    field: switch (p.traits[name]?.firstOrNull) {
      null => '',
      final label => special == null ? label : _toKey(label, special),
    },
};

String _text(Object? v) => v == null ? '' : '$v';

/// Decimals arrive as text.
double? _number(Object? v) => v is num ? v.toDouble() : double.tryParse(_text(v));

/// A list that may arrive as JSON text or separated by commas.
List<dynamic> _list(Object? v) {
  if (v is List) return v;
  final s = _text(v).trim();
  if (s.isEmpty) return const [];
  if (s.startsWith('[')) return jsonDecode(s) as List;
  return s.split(',').map((e) => e.trim()).toList();
}

int _heightCm(double? h) => switch (h) {
  null || <= 0 => 170,
  < 3 => (h * 100).round(),
  // Older clients may have stored feet.
  < 9 => (h * 30.48).round(),
  _ => h.round(),
};

/// The main photo first, then the gallery.
String? primaryPhotoOf(Map<String, dynamic> j) => switch (_text(j['primary_image'])) { '' => null, final url => url };
List<String> galleryOf(Map<String, dynamic> j) => [
  for (final g in _list(j['gallery_urls']))
    if (_text(g is Map ? g['url'] : g) case final url when url.isNotEmpty) url,
];

/// [local] supplies what the server does not store.
Profile profileFromServer(Map<String, dynamic> j, {required String userId, required Verification verification, Profile? local}) {
  final born = DateTime.tryParse(_text(j['dob']));
  final languages = [for (final l in _list(j['languages'])) '$l'];
  return Profile(
    id: userId,
    gender: _genders.entries.where((e) => e.value == j['gender']).firstOrNull?.key ?? local?.gender ?? Gender.lgbtq,
    name: _text(j['full_name']),
    birthDate: born,
    age: born == null ? 18 : Validators.ageOn(born, DateTime.now()),
    city: _text(j['location']),
    latitude: _number(j['latitude']),
    longitude: _number(j['longitude']),
    profession: switch (_text(j['occupation'])) { '' => '', final v => _toLabel(v, _professions, titleCase: true) },
    maritalStatus: switch (_text(j['relationship_status'])) { '' => '', final v => _toLabel(v, _marital) },
    heightCm: _heightCm(_number(j['height'])),
    about: _text(j['bio']),
    interests: [for (final i in _list(j['Interests'])) if (i is Map) _text(i['name'])],
    photos: [?primaryPhotoOf(j), ...galleryOf(j)],
    lookingFor: switch (_text(j['looking_for'])) { '' => const [], final v => [_toLabel(v, _goals)] },
    traits: {
      for (final MapEntry(key: name, value: (field, special)) in _traits.entries)
        if (_text(j[field]) case final v when v.isNotEmpty) name: [special == null ? v : _toLabel(v, special)],
      if (languages.isNotEmpty) 'Languages': languages,
      'Net worth': ?local?.traits['Net worth'],
    },
    verification: verification,
    education: local?.education ?? '',
    telegram: local?.telegram,
  );
}

/// Another member as shown in the feed or on their page. Their `id` is a profile id.
Profile memberFromServer(Map<String, dynamic> j) {
  final p = profileFromServer(j, userId: _text(j['id']), verification: j['is_verified'] == true ? Verification.verified : Verification.none);
  return Profile.fromJson({...p.toJson(), 'distance_km': _number(j['distance_km']), if (_number(j['height']) == null) 'height_cm': 0});
}
