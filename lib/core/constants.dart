class AppInfo {
  static const name = 'Golden Match';
  static const tagline = 'Private. Exclusive. Yours.';
  // TODO: set the real support address before release.
  static const supportEmail = 'care@goldenmatch.example';
}

const kLookingFor = ['Friendship', 'Dating', 'Long-term relationship', 'Marriage'];

/// Profile detail categories: whether several may be picked, and the options.
/// The server accepts only these answers; see `profile_mapper.dart` before changing them.
const kTraits = <String, (bool, List<String>)>{
  'Body type': (false, ['Slim', 'Athletic', 'Average', 'Muscular', 'Few extra lbs', 'Big & beautiful']),
  'Appearance': (false, ['Elegant', 'Casual', 'Glamorous', 'Natural']),
  'Languages': (true, ['English', 'Urdu', 'Hindi', 'Arabic', 'French']),
  'English level': (false, ['Basic', 'Intermediate', 'Fluent', 'Native']),
  'Race / ethnicity': (false, ['Asian', 'Middle Eastern', 'European', 'African', 'Latin', 'Other']),
  'Smoking': (false, ['No', 'Sometimes', 'Socially', 'Yes']),
  'Kids': (false, ['Have, want more', "Have, don't want more", "Don't have, want", "Don't have, don't want"]),
  'Net worth': (false, ['Prefer not to say', 'Under \$50k', '\$50k-\$200k', '\$200k+']),
};
/// Invitations a man may send without a plan.
const kFreeInvitations = 8;

const kAppVersion = '1.0.0 (1)';
const kCities = ['Karachi', 'Lahore', 'Islamabad', 'Dubai', 'Delhi', 'Mumbai'];
const kEducation = ["Bachelor's", "Master's", 'MBA', 'MBBS', 'PhD', 'Professional Diploma'];
const kProfessions = [
  'Doctor',
  'Software Engineer',
  'Architect',
  'Designer',
  'Lecturer',
  'Entrepreneur',
  'Lawyer',
  'Banker',
  'Marketing Lead',
  'Pilot',
  'Chef',
  'Data Analyst',
];
const kMarital = ['Never married', 'Divorced', 'Widowed', 'Separated'];

String photoUrl(String id, [int width = 600]) => 'https://images.unsplash.com/photo-$id?auto=format&fit=crop&w=$width&q=75';

/// Lifestyle imagery used for banners and galleries.
class Scenes {
  static final heart = photoUrl('1518199266791-5375a83190b7', 900);
  static final couple = photoUrl('1516589178581-6cd7833ae3b2', 900);
  static final lake = photoUrl('1501785888041-af3ef285b470', 900);
  static final coffee = photoUrl('1495474472287-4d71bcdd2085', 900);
  static final books = photoUrl('1512820790803-83ca734da794', 900);
  static final travel = photoUrl('1476514525535-07fb3b4ae5f1', 900);
  static final dinner = photoUrl('1414235077428-338989a2e8c0', 900);
  static final nature = photoUrl('1469474968028-56623f02e42e', 900);
  static final all = [coffee, travel, books, lake, dinner, nature];
}
