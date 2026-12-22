import 'profile.dart';

/// [total] counts all pages.
typedef DiscoverPage = ({List<Profile> people, int total, bool hasMore});

abstract class ProfileRepository {
  /// The signed-in member's profile, or null before profile setup is finished.
  Future<Profile?> me();
  Future<Profile> save(Profile profile);
  Future<Profile> byId(String id);

  /// One page of members the viewer is allowed to see. Pages start at 1.
  Future<DiscoverPage> discover({int page = 1});

  /// Returns the address to store in `Profile.photos`.
  Future<String> uploadPhoto(String localPhoto);

  /// Sends a selfie for review. The result stays pending until the server decides.
  Future<Profile> submitSelfie(String localPhoto);
}
