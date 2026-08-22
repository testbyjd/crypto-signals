import 'dart:ui' as ui;

import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import '../../core/networking/api_client.dart';
import 'installation_store.dart';

class InstallationService {
  InstallationService({
    required ApiClient apiClient,
    required InstallationStore store,
  })  : _apiClient = apiClient,
        _store = store;

  final ApiClient _apiClient;
  final InstallationStore _store;

  Future<void> ensureRegistered() async {
    final existing = await _store.read();
    if (existing != null) {
      await _touch(existing);
      return;
    }

    final installationId = await _store.createInstallationId();
    final response = await _apiClient.postJson(
      '/installations',
      body: {
        'id': installationId,
        'platform': AppConfig.platform,
        'appVersion': AppConfig.appVersion,
        'locale': _localeTag(),
        'timezone': _timezoneName(),
        'notificationsEnabled': false,
      },
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    await _store.save(
      InstallationCredentials(
        installationId: data['installationId'] as String? ?? installationId,
        secret: data['secret'] as String? ?? '',
      ),
    );
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final credentials = await _requireCredentials();
    await _apiClient.putJson(
      '/installations/${credentials.installationId}',
      body: {
        'notificationsEnabled': enabled,
        'locale': _localeTag(),
        'timezone': _timezoneName(),
      },
      options: Options(headers: _authHeaders(credentials)),
    );
  }

  Future<void> updatePushToken(String token) async {
    final credentials = await _requireCredentials();
    await _apiClient.putJson(
      '/installations/${credentials.installationId}/push-token',
      body: {'fcmToken': token},
      options: Options(headers: _authHeaders(credentials)),
    );
  }

  Future<void> updatePreferences({
    required bool quietHoursEnabled,
    required String quietHoursStart,
    required String quietHoursEnd,
    required bool notificationsEnabled,
  }) async {
    final credentials = await _requireCredentials();
    await _apiClient.putJson(
      '/installations/${credentials.installationId}/preferences',
      body: {
        'categoriesEnabled': notificationsEnabled
            ? ['signal_updates', 'daily_brief']
            : <String>[],
        if (quietHoursEnabled) ...{
          'quietHoursStart': quietHoursStart,
          'quietHoursEnd': quietHoursEnd,
        },
      },
      options: Options(headers: _authHeaders(credentials)),
    );
  }

  Future<void> deleteInstallation() async {
    final credentials = await _store.read();
    if (credentials == null) {
      return;
    }
    try {
      await _apiClient.deleteJson(
        '/installations/${credentials.installationId}',
        options: Options(headers: _authHeaders(credentials)),
      );
    } finally {
      await _store.clear();
    }
  }

  Future<InstallationCredentials> _requireCredentials() async {
    final credentials = await _store.read();
    if (credentials == null) {
      await ensureRegistered();
      final created = await _store.read();
      if (created == null) {
        throw StateError('Installation registration failed.');
      }
      return created;
    }
    return credentials;
  }

  Future<void> _touch(InstallationCredentials credentials) async {
    await _apiClient.putJson(
      '/installations/${credentials.installationId}',
      body: {
        'appVersion': AppConfig.appVersion,
        'locale': _localeTag(),
        'timezone': _timezoneName(),
      },
      options: Options(headers: _authHeaders(credentials)),
    );
  }

  Map<String, String> _authHeaders(InstallationCredentials credentials) {
    return {'Authorization': 'Bearer ${credentials.secret}'};
  }

  String _localeTag() {
    final locale = ui.PlatformDispatcher.instance.locale;
    final country = locale.countryCode;
    if (country == null || country.isEmpty) {
      return locale.languageCode;
    }
    return '${locale.languageCode}-$country';
  }

  String _timezoneName() {
    final offset = DateTime.now().timeZoneOffset;
    final totalMinutes = offset.inMinutes;
    final sign = totalMinutes < 0 ? '-' : '+';
    final absMinutes = totalMinutes.abs();
    final hours = (absMinutes ~/ 60).toString().padLeft(2, '0');
    final minutes = (absMinutes % 60).toString().padLeft(2, '0');
    return 'UTC$sign$hours:$minutes';
  }
}