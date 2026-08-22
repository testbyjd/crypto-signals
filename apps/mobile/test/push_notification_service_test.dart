import 'package:crypto_signals/core/notifications/push_service_factory.dart';
import 'package:crypto_signals/core/notifications/push_notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('push service factory returns no-op when Firebase disabled', () {
    final service = createPushNotificationService();
    expect(service, isA<NoOpPushNotificationService>());
  });

  test('no-op push service reports unavailable availability', () async {
    final service = createPushNotificationService();
    expect(await service.initialize(), PushAvailability.unavailable);
    expect(await service.readToken(), isNull);
  });
}
