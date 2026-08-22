import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../firebase_options.example.dart'
    if (dart.library.io) '../../firebase_options.dart' as firebase_options;
import 'push_notification_service.dart';

PushNotificationService createFirebasePushNotificationService() {
  return FirebasePushNotificationService();
}

class FirebasePushNotificationService implements PushNotificationService {
  FirebasePushNotificationService({
    FirebaseMessaging? messaging,
  }) : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;
  final _tokenController = StreamController<String>.broadcast();
  final _deepLinkController = StreamController<PushDeepLink>.broadcast();
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;

  @override
  Stream<String> get tokenRefreshStream => _tokenController.stream;

  @override
  Stream<PushDeepLink> get deepLinkStream => _deepLinkController.stream;

  @override
  Future<PushAvailability> initialize() async {
    try {
      await Firebase.initializeApp(
        options: firebase_options.DefaultFirebaseOptions.currentPlatform,
      );
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        _deepLinkController.add(PushDeepLink.fromMessageData(initialMessage.data));
      }
      _tokenSubscription = _messaging.onTokenRefresh.listen(_tokenController.add);
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _deepLinkController.add(PushDeepLink.fromMessageData(message.data));
      });
      _foregroundSubscription = FirebaseMessaging.onMessage.listen((_) {});
      return PushAvailability.available;
    } catch (_) {
      return PushAvailability.unavailable;
    }
  }

  @override
  Future<PushPermissionState> requestPermission() async {
    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      return PushPermissionState.granted;
    }
    return currentPermission();
  }

  @override
  Future<PushPermissionState> currentPermission() async {
    final settings = await _messaging.getNotificationSettings();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized ||
      AuthorizationStatus.provisional =>
        PushPermissionState.granted,
      AuthorizationStatus.denied => PushPermissionState.denied,
      AuthorizationStatus.notDetermined => PushPermissionState.notDetermined,
    };
  }

  @override
  Future<String?> readToken() async {
    try {
      return _messaging.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    await _tokenController.close();
    await _deepLinkController.close();
  }
}
