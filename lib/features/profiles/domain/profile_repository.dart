import 'profile.dart';

abstract class ProfileRepository {
  /// The signed-in member's profile, or null before profile setup is finished.
  Future<Profile?> me();
  Future<Profile> save(Profile profile);
  Future<Profile> byId(String id);

  /// Members the viewer is allowed to see that pass the search and filters.
  Future<List<Profile>> discover({ProfileFilter filter = const ProfileFilter(), String query = ''});

  /// Returns the address to store in `Profile.photos`.
  Future<String> uploadPhoto(String localPhoto);

  /// Sends a selfie for review. The result stays pending until the server decides.
  Future<Profile> submitSelfie(String localPhoto);
}
