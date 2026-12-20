import 'package:equatable/equatable.dart';

const kWhoCanInvite = ['Everyone', 'Verified members', 'Members with a plan', 'Nobody'];

class Settings extends Equatable {
  const Settings({
    this.hideProfile = false,
    this.showOnline = true,
    this.whoCanInvite = 'Verified members',
    this.pushInvitations = true,
    this.pushMessages = true,
    this.emailUpdates = false,
  });

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    hideProfile: j['hide_profile'] as bool? ?? false,
    showOnline: j['show_online'] as bool? ?? true,
    whoCanInvite: j['who_can_invite'] as String? ?? 'Verified members',
    pushInvitations: j['push_invitations'] as bool? ?? true,
    pushMessages: j['push_messages'] as bool? ?? true,
    emailUpdates: j['email_updates'] as bool? ?? false,
  );

  final bool hideProfile, showOnline, pushInvitations, pushMessages, emailUpdates;
  final String whoCanInvite;

  Map<String, dynamic> toJson() => {
    'hide_profile': hideProfile,
    'show_online': showOnline,
    'who_can_invite': whoCanInvite,
    'push_invitations': pushInvitations,
    'push_messages': pushMessages,
    'email_updates': emailUpdates,
  };

  Settings copyWith({bool? hideProfile, bool? showOnline, String? whoCanInvite, bool? pushInvitations, bool? pushMessages, bool? emailUpdates}) => Settings(
    hideProfile: hideProfile ?? this.hideProfile,
    showOnline: showOnline ?? this.showOnline,
    whoCanInvite: whoCanInvite ?? this.whoCanInvite,
    pushInvitations: pushInvitations ?? this.pushInvitations,
    pushMessages: pushMessages ?? this.pushMessages,
    emailUpdates: emailUpdates ?? this.emailUpdates,
  );

  @override
  List<Object?> get props => [hideProfile, showOnline, whoCanInvite, pushInvitations, pushMessages, emailUpdates];
}

/// Settings are kept on the device and copied to the server.
abstract class SettingsRepository {
  Future<Settings> load();
  Future<void> save(Settings settings);
}
