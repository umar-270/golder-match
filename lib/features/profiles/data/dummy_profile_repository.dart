import '../../../core/constants.dart';
import '../domain/profile.dart';

/// Stand-ins for "my own" pictures: crops of one person, so every photo shows the same face.
List<String> samplePhotos(Gender gender) {
  if (gender == Gender.lgbtq) return [for (var i = 1; i <= 6; i++) 'mono:me$i'];
  final base = photoUrl(gender == Gender.male ? '1539571696357-5a69c17a67c6' : '1554151228-14d9def656e4');
  return [base, '$base&flip=h', '$base&sat=-100', '$base&h=600&crop=faces', '$base&bri=8', '$base&sepia=40'];
}

const _interestSets = [
  ['Travel', 'Reading', 'Coffee'],
  ['Cooking', 'Music', 'Gardening'],
  ['Fitness', 'Travel', 'Photography'],
  ['Art', 'Movies', 'Coffee'],
  ['Reading', 'Poetry', 'Volunteering'],
  ['Hiking', 'Photography', 'Music'],
];

const _scenes = [
  '1495474472287-4d71bcdd2085',
  '1476514525535-07fb3b4ae5f1',
  '1512820790803-83ca734da794',
  '1501785888041-af3ef285b470',
  '1414235077428-338989a2e8c0',
  '1469474968028-56623f02e42e',
];

// id, name, age, city, profession, education, height, income, marital, photo, bio
typedef _Row = (String, String, int, String, String, String, String, String, String, String, String);

const List<_Row> _women = [
  (
    'w1',
    'Ayesha Khan',
    26,
    'Karachi',
    'Doctor',
    'MBBS',
    "5'5\"",
    '\$20k – \$50k',
    'Never married',
    '1494790108377-be9c29b29330',
    'Paediatric resident who unwinds with sea views and long calls with family. Looking for kindness before anything else.',
  ),
  (
    'w2',
    'Zara Malik',
    28,
    'Lahore',
    'Architect',
    "Master's",
    "5'6\"",
    '\$20k – \$50k',
    'Never married',
    '1438761681033-6461ffad8d80',
    'I restore old havelis and love the stories inside them. Chai over coffee, always.',
  ),
  (
    'w3',
    'Hira Ahmed',
    25,
    'Islamabad',
    'Software Engineer',
    "Bachelor's",
    "5'4\"",
    '\$20k – \$50k',
    'Never married',
    '1544005313-94ddf0286df2',
    'Builds apps by day, hikes Margalla trails on weekends. Honest conversations are my thing.',
  ),
  (
    'w4',
    'Priya Sharma',
    27,
    'Delhi',
    'Marketing Lead',
    'MBA',
    "5'5\"",
    '\$50k – \$100k',
    'Never married',
    '1534528741775-53994a69daeb',
    'Campaigns, classical dance and a soft spot for street food. Family is my anchor.',
  ),
  (
    'w5',
    'Sana Sheikh',
    29,
    'Dubai',
    'Banker',
    "Master's",
    "5'7\"",
    '\$50k – \$100k',
    'Never married',
    '1517841905240-472988babdf9',
    'Private banking in DIFC, pottery on Saturdays. I value ambition with a gentle heart.',
  ),
  (
    'w6',
    'Ananya Iyer',
    24,
    'Mumbai',
    'Designer',
    "Bachelor's",
    "5'3\"",
    'Up to \$20k',
    'Never married',
    '1524504388940-b1c1722653e1',
    'Textile designer obsessed with colour. Monsoon walks and old Hindi songs make my day.',
  ),
  (
    'w7',
    'Mariam Raza',
    31,
    'Karachi',
    'Lawyer',
    "Master's",
    "5'6\"",
    '\$20k – \$50k',
    'Divorced',
    '1531746020798-e6953c6e8e04',
    'Corporate counsel, weekend baker. I know what I want and I am happy to take it slowly.',
  ),
  (
    'w8',
    'Noor Fatima',
    23,
    'Lahore',
    'Lecturer',
    "Master's",
    "5'2\"",
    'Prefer not to say',
    'Never married',
    '1488426862026-3ee34a7d66df',
    'I teach literature and collect second-hand poetry books. Tell me your favourite line.',
  ),
  (
    'w9',
    'Alina Qureshi',
    27,
    'Dubai',
    'Entrepreneur',
    'MBA',
    "5'8\"",
    '\$100k+',
    'Never married',
    '1529626455594-4ff0802cfb7e',
    'Founder of a small skincare label. Curious, driven, and a very good road-trip companion.',
  ),
  (
    'w10',
    'Ritika Kapoor',
    30,
    'Delhi',
    'Data Analyst',
    "Master's",
    "5'4\"",
    '\$20k – \$50k',
    'Never married',
    '1573496359142-b8d87734a5a2',
    'Numbers at work, watercolours at home. Looking for a partner who is also a friend.',
  ),
  (
    'w11',
    'Mehwish Ali',
    32,
    'Islamabad',
    'Doctor',
    'PhD',
    "5'5\"",
    '\$50k – \$100k',
    'Widowed',
    '1580489944761-15a19d654956',
    'Public health researcher and proud aunt. Calm, grounded and ready for a new chapter.',
  ),
  (
    'w12',
    'Kavya Menon',
    33,
    'Mumbai',
    'Chef',
    'Professional Diploma',
    "5'6\"",
    '\$20k – \$50k',
    'Never married',
    '1508214751196-bcfd4ca60f91',
    'Pastry chef. I will feed you first and ask questions later.',
  ),
  (
    'w13',
    'Dua Siddiqui',
    28,
    'Karachi',
    'Pilot',
    "Bachelor's",
    "5'7\"",
    '\$50k – \$100k',
    'Never married',
    '1502823403499-6ccfcf4fb453',
    'First officer who keeps a journal from every city. Looking for someone rooted.',
  ),
  (
    'w14',
    'Sara Hussain',
    25,
    'Lahore',
    'Designer',
    "Bachelor's",
    "5'4\"",
    'Up to \$20k',
    'Never married',
    '1487412720507-e7ab37603c6f',
    'Product designer, plant mum, and an unreasonably competitive carrom player.',
  ),
];

const List<_Row> _men = [
  (
    'm1',
    'Hamza Tariq',
    30,
    'Karachi',
    'Software Engineer',
    "Master's",
    "5'11\"",
    '\$50k – \$100k',
    'Never married',
    '1500648767791-00dcc994a43e',
    'Engineering manager who still loves to code. Weekends are for cricket and my parents.',
  ),
  (
    'm2',
    'Bilal Aslam',
    33,
    'Lahore',
    'Entrepreneur',
    'MBA',
    "6'0\"",
    '\$100k+',
    'Never married',
    '1507003211169-0a1dd7228f2d',
    'Running a logistics company and learning to cook properly. Values matter to me.',
  ),
  (
    'm3',
    'Arjun Mehta',
    29,
    'Mumbai',
    'Architect',
    "Master's",
    "5'10\"",
    '\$20k – \$50k',
    'Never married',
    '1506794778202-cad84cf45f1d',
    'I design quiet homes in a loud city. Film photography and filter coffee.',
  ),
  (
    'm4',
    'Omar Farooq',
    34,
    'Dubai',
    'Banker',
    'MBA',
    "5'11\"",
    '\$100k+',
    'Divorced',
    '1519085360753-af0119f7cbe7',
    'Finance by profession, sailing by passion. Looking for warmth and honesty.',
  ),
  (
    'm5',
    'Rohan Verma',
    31,
    'Delhi',
    'Lawyer',
    "Master's",
    "5'9\"",
    '\$50k – \$100k',
    'Never married',
    '1492562080023-ab3db95bfbce',
    'Litigator with a soft side: dogs, ghazals and long drives.',
  ),
  (
    'm6',
    'Usman Javed',
    28,
    'Islamabad',
    'Doctor',
    'MBBS',
    "6'1\"",
    '\$20k – \$50k',
    'Never married',
    '1522075469751-3a6694fb2f61',
    'Surgical resident. Rare free time goes to the northern areas with a camera.',
  ),
];

/// Converts `5'6"` to `168 cm`.
String _cm(String feet) {
  final parts = feet.replaceAll('"', '').split("'");
  return '${((int.parse(parts[0]) * 12 + int.parse(parts[1])) * 2.54).round()} cm';
}

Map<String, List<String>> _traits(Gender g, int i, String netWorth) => {
  'Body type': [kTraits['Body type']!.$2[i % 3]],
  'Languages': ['English', if (i.isEven) 'Urdu' else 'Hindi'],
  'English level': [i.isEven ? 'Fluent' : 'Native'],
  'Smoking': [i % 5 == 0 ? 'Sometimes' : 'Never'],
  'Kids': [i % 4 == 0 ? '1' : 'None'],
  'Net worth': [
    netWorth.startsWith('Under')
        ? 'Under \$50k'
        : netWorth.startsWith('\$50k')
        ? '\$50k-\$200k'
        : netWorth.startsWith('Prefer')
        ? netWorth
        : '\$200k+',
  ],
};

Profile _build(_Row r, Gender g, int i) => Profile(
  id: r.$1,
  name: r.$2,
  age: r.$3,
  gender: g,
  city: r.$4,
  profession: r.$5,
  education: r.$6,
  height: _cm(r.$7),
  maritalStatus: r.$9,
  about: r.$11,
  interests: _interestSets[i % _interestSets.length],
  photos: [r.$10.startsWith('mono:') ? r.$10 : photoUrl(r.$10), photoUrl(_scenes[i % 6]), photoUrl(_scenes[(i + 2) % 6])],
  verification: i % 5 == 4 ? Verification.pending : Verification.verified,
  online: i % 3 == 0,
  lookingFor: [kLookingFor[3 + i % 2]],
  traits: _traits(g, i, r.$8),
);

// LGBTQ+ sample members use initials, so no real person's photo is labelled this way.
const List<_Row> _lgbtq = [
  ('x1', 'Sam Rizvi', 27, 'Karachi', 'Designer', "Bachelor's", "5'8\"", 'Prefer not to say', 'Never married', 'mono:x1', 'Illustrator, night walker and a patient listener.'),
  ('x2', 'Alex Fernandes', 30, 'Mumbai', 'Software Engineer', "Master's", "5'10\"", 'Prefer not to say', 'Never married', 'mono:x2', 'Board games, long rides and honest talk.'),
  ('x3', 'Noor Haddad', 26, 'Dubai', 'Lecturer', "Master's", "5'6\"", 'Prefer not to say', 'Never married', 'mono:x3', 'Teaches history and bakes on Sundays.'),
  ('x4', 'Kiran Bedi', 29, 'Delhi', 'Chef', 'Professional Diploma', "5'7\"", 'Prefer not to say', 'Never married', 'mono:x4', 'Feeding friends is how I say hello.'),
];

class DummyProfileRepository implements ProfileRepository {
  DummyProfileRepository({this.latency = const Duration(milliseconds: 900)});
  final Duration latency;

  final List<Profile> _all = [
    for (var i = 0; i < _women.length; i++) _build(_women[i], Gender.female, i),
    for (var i = 0; i < _men.length; i++) _build(_men[i], Gender.male, i),
    for (var i = 0; i < _lgbtq.length; i++) _build(_lgbtq[i], Gender.lgbtq, i),
  ];

  @override
  Future<List<Profile>> fetchAll() => Future.delayed(latency, () => List.of(_all));

  @override
  Profile byId(String id) => _all.firstWhere(
    (p) => p.id == id,
    orElse: () => me(switch (id) { 'me_f' => Gender.female, 'me_x' => Gender.lgbtq, _ => Gender.male }),
  );

  @override
  Profile me(Gender gender) {
    final (id, name, age, city, profession, height) = switch (gender) {
      Gender.male => ('me_m', 'Zayan Mirza', 29, 'Lahore', 'Software Engineer', '180 cm'),
      Gender.female => ('me_f', 'Mahira Noor', 26, 'Karachi', 'Designer', '165 cm'),
      Gender.lgbtq => ('me_x', 'Rumi Shah', 27, 'Karachi', 'Designer', '170 cm'),
    };
    return Profile(
      id: id,
      name: name,
      age: age,
      gender: gender,
      city: city,
      profession: profession,
      education: "Bachelor's",
      height: height,
      maritalStatus: 'Never married',
      about: 'Family-minded, curious about the world and hoping to meet someone sincere.',
      interests: const ['Travel', 'Coffee', 'Reading'],
      photos: [samplePhotos(gender).first],
      verification: Verification.none,
      lookingFor: const ['Relationship'],
      traits: const {'Languages': ['English', 'Urdu']},
    );
  }
}
