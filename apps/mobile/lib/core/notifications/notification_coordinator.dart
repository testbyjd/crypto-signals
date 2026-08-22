import 'dart:async';

import '../installation/installation_service.dart';
import 'push_notification_service.dart';
import 'push_service_factory.dart';

class NotificationCoordinator {
  NotificationCoordinator({
    required InstallationService installationService,
    PushNotificationService? pushService,
  })  : _installationService = installationService,
        _pushService = pushService ?? createPushNotificationService();

  final InstallationService _installationService;
  final PushNotificationService _pushService;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<PushDeepLink>? _deepLinkSubscription;

  PushNotificationService get pushService => _pushService;

  Stream<PushDeepLink> get deepLinks => _pushService.deepLinkStream;

  Future<PushAvailability> initialize() async {
    await _installationService.ensureRegistered();
    final availability = await _pushService.initialize();
    _tokenSubscription ??= _pushService.tokenRefreshStream.listen(_syncToken);
    return availability;
  }

  Future<PushPermissionResult> enableNotifications() async {
    final permission = await _pushService.requestPermission();
    if (permission != PushPermissionState.granted) {
      return PushPermissionResult(
        enabled: false,
        permission: permission,
        message: switch (permission) {
          PushPermissionState.permanentlyDenied =>
            'Notification permission is blocked in system settings.',
          PushPermissionState.denied =>
            'Notification permission was denied on this device.',
          _ => 'Notification permission is not granted yet.',
        },
      );
    }

    await _installationService.setNotificationsEnabled(true);
    await _syncToken(await _pushService.readToken());
    return PushPermissionResult(
      enabled: true,
      permission: permission,
    );
  }

  Future<void> disableNotifications() async {
    await _installationService.setNotificationsEnabled(false);
  }

  Future<PushPermissionState> refreshPermissionState() {
    return _pushService.currentPermission();
  }

  Future<void> syncPreferences({
    required bool quietHoursEnabled,
    required String quietHoursStart,
    required String quietHoursEnd,
    required bool notificationsEnabled,
  }) {
    return _installationService.updatePreferences(
      quietHoursEnabled: quietHoursEnabled,
      quietHoursStart: quietHoursStart,
      quietHoursEnd: quietHoursEnd,
      notificationsEnabled: notificationsEnabled,
    );
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _deepLinkSubscription?.cancel();
    await _pushService.dispose();
  }

  Future<void> _syncToken(String? token) async {
    if (token == null || token.isEmpty) {
      return;
    }
    await _installationService.updatePushToken(token);
  }
}

class PushPermissionResult {
  const PushPermissionResult({
    required this.enabled,
    required this.permission,
    this.message,
  });

  final bool enabled;
  final PushPermissionState permission;
  final String? message;
}
