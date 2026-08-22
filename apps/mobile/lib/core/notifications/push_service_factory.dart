import 'dart:async';

import 'package:permission_handler/permission_handler.dart';

import '../config/app_config.dart';
import 'firebase_push_service.dart';
import 'push_notification_service.dart';

class NoOpPushNotificationService implements PushNotificationService {
  final _deepLinkController = StreamController<PushDeepLink>.broadcast();

  @override
  Stream<PushDeepLink> get deepLinkStream => _deepLinkController.stream;

  @override
  Stream<String> get tokenRefreshStream => const Stream.empty();

  @override
  Future<PushAvailability> initialize() async {
    return PushAvailability.unavailable;
  }

  @override
  Future<PushPermissionState> requestPermission() async {
    return currentPermission();
  }

  @override
  Future<PushPermissionState> currentPermission() async {
    final status = await Permission.notification.status;
    return _mapPermission(status);
  }

  @override
  Future<String?> readToken() async {
    return null;
  }

  @override
  Future<void> dispose() async {
    await _deepLinkController.close();
  }

  PushPermissionState _mapPermission(PermissionStatus status) {
    return switch (status) {
      PermissionStatus.granted || PermissionStatus.limited => PushPermissionState.granted,
      PermissionStatus.permanentlyDenied => PushPermissionState.permanentlyDenied,
      PermissionStatus.denied => PushPermissionState.denied,
      _ => PushPermissionState.notDetermined,
    };
  }
}

PushNotificationService createPushNotificationService() {
  if (!AppConfig.firebaseEnabled) {
    return NoOpPushNotificationService();
  }
  return FirebasePushNotificationService();
}
