import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class InstallationCredentials {
  const InstallationCredentials({
    required this.installationId,
    required this.secret,
  });

  final String installationId;
  final String secret;
}

class InstallationStore {
  InstallationStore({
    FlutterSecureStorage? secureStorage,
    SharedPreferences? prefs,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _prefs = prefs;

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _prefs;

  static const _installationIdKey = 'installation_id';
  static const _secretKey = 'installation_secret';

  Future<void> bindPreferences(SharedPreferences prefs) async {
    _prefs = prefs;
  }

  Future<InstallationCredentials?> read() async {
    final installationId = _prefs?.getString(_installationIdKey);
    if (installationId == null || installationId.isEmpty) {
      return null;
    }
    final secret = await _secureStorage.read(key: _secretKey);
    if (secret == null || secret.isEmpty) {
      return null;
    }
    return InstallationCredentials(
      installationId: installationId,
      secret: secret,
    );
  }

  Future<String> createInstallationId() async {
    final existing = _prefs?.getString(_installationIdKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = const Uuid().v4();
    await _prefs?.setString(_installationIdKey, generated);
    return generated;
  }

  Future<void> save(InstallationCredentials credentials) async {
    await _prefs?.setString(_installationIdKey, credentials.installationId);
    await _secureStorage.write(key: _secretKey, value: credentials.secret);
  }

  Future<void> clear() async {
    await _prefs?.remove(_installationIdKey);
    await _secureStorage.delete(key: _secretKey);
  }
}
