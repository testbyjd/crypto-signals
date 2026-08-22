import 'package:crypto_signals/core/notifications/push_notification_service.dart';
import 'package:crypto_signals/data/api/api_mappers.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('API mappers', () {
    test('maps performance exclusions note from API payload', () {
      const note =
          'Headline performance is calculated without leverage. Fees excluded.';
      final metrics = mapPerformanceMetrics({
        'range': '30d',
        'sampleSize': 3,
        'publishedCount': 5,
        'triggeredCount': 3,
        'wins': 1,
        'losses': 2,
        'expired': 0,
        'cancelled': 1,
        'notTriggered': 1,
        'ambiguous': 0,
        'tp1HitCount': 1,
        'tp1Eligible': 3,
        'tp1HitRate': '0.3333',
        'averageReturn': '1.2500',
        'maxLosingStreak': 2,
        'methodologyVersion': '1.0',
        'exclusionsNote': note,
      });

      expect(metrics.exclusionsNote, note);
    });

    test('maps degraded bootstrap health to delayed service state', () {
      final home = mapHomeData(
        homeJson: {
          'marketState': 'NEUTRAL',
          'marketPulse': [],
          'activeSignals': [],
          'recentOutcomes': [],
          'cacheTimestamps': {'marketData': '2026-08-22T08:00:00Z'},
        },
        bootstrapJson: {
          'marketDataHealth': {
            'status': 'degraded',
            'provider': 'mock',
            'message': 'Provider lag detected.',
          },
        },
      );

      expect(home.serviceHealth, ServiceHealth.delayed);
      expect(home.serviceMessage, 'Provider lag detected.');
    });
  });

  group('Push deep links', () {
    test('opens signal detail path from slug payload', () {
      final link = PushDeepLink.fromMessageData({
        'signal_slug': 'btc-usdt-long-demo',
      });

      expect(link.path, '/signals/btc-usdt-long-demo');
      expect(link.signalSlug, 'btc-usdt-long-demo');
    });

    test('honours explicit deep link path', () {
      final link = PushDeepLink.fromMessageData({
        'deep_link': '/performance',
      });

      expect(link.path, '/performance');
    });
  });
}
