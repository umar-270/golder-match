import 'dart:convert';

import '../../features/profiles/domain/profile.dart';
import '../errors.dart';
import '../network/api_client.dart';
import '../network/api_log.dart';
import '../storage/stores.dart';

/// Whether [id] belongs to a real member; demo members have ids such as `w4`.
bool isServerId(String id) => int.tryParse(id) != null;

/// TODO API: stands in for the server. Every record is JSON shaped like the API's,
/// saved on the device so it survives restarts.
class MockDb {
  MockDb({required this.prefs, required this.secure, this.latency = const Duration(milliseconds: 500)});
  final KeyValueStore prefs;
  final SecureStore secure;
  final Duration latency;

  static const _dbKey = 'mock_db';

  /// Real members shown since the app started, by profile id.
  final seen = <String, Profile>{};

  Future<void> wait() => latency == Duration.zero ? Future<void>.value() : Future<void>.delayed(latency);

  Map<String, dynamic> _all() => jsonDecode(prefs.read(_dbKey) ?? '{}') as Map<String, dynamic>;

  Future<String> userId() async {
    final id = await secure.read(kUserIdKey);
    if (id == null) throw const AppException('unauthorized', 'Please sign in again.');
    return id;
  }

  /// Notes in the debug console that [what] came from here, not from the server.
  MockDb log(String what) {
    demoLog(what);
    return this;
  }

  /// The signed-in member's records.
  Future<Map<String, dynamic>> mine() async => (_all()[await userId()] as Map<String, dynamic>?) ?? {};

  Future<void> update(void Function(Map<String, dynamic> data) change) async {
    final id = await userId();
    final all = _all();
    final data = (all[id] as Map<String, dynamic>?) ?? <String, dynamic>{};
    change(data);
    all[id] = data;
    await prefs.write(_dbKey, jsonEncode(all));
  }

  Future<void> remove(String id) async {
    final all = _all()..remove(id);
    await prefs.write(_dbKey, jsonEncode(all));
  }

  int _seq = 0;
  String newId(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';
}

/// A JSON array stored under [key].
List<Map<String, dynamic>> rows(Map<String, dynamic> data, String key) => [
  for (final r in data[key] as List? ?? const []) r as Map<String, dynamic>,
];
