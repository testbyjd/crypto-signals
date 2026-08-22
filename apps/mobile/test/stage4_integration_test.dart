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
        'closedRecords': [
          {
            'slug': 'btc-win',
            'pairLabel': 'BTC/USDT',
            'direction': 'LONG',
            'marketType': 'SPOT',
            'outcome': 'WIN',
            'closedAt': '2026-08-22T08:00:00Z',
            'normalizedReturn': '2.5000',
          },
          {
            'slug': 'eth-loss',
            'pairLabel': 'ETH/USDT',
            'direction': 'SHORT',
            'marketType': 'FUTURES',
            'outcome': 'LOSS',
            'closedAt': '2026-08-21T08:00:00Z',
            'normalizedReturn': '-1.0000',
          },
        ],
        'methodologyVersion': '1.0',
        'exclusionsNote': note,
      });

      expect(metrics.exclusionsNote, note);
      expect(metrics.closedRecords, hasLength(2));
      expect(metrics.returnRecords, hasLength(2));
      expect(metrics.closedRecords.first.marketType, MarketType.spot);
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
        serverTime: DateTime.parse('2026-08-22T08:01:00Z'),
      );

      expect(home.serviceHealth, ServiceHealth.delayed);
      expect(home.serviceMessage, 'Provider lag detected.');
    });

    test('derives exact live, delayed, stale and offline freshness states', () {
      final now = DateTime.parse('2026-08-22T08:20:00Z');
      expect(
        deriveMarketFreshness(
          providerHealth: ServiceHealth.healthy,
          updatedAt: DateTime.parse('2026-08-22T08:19:00Z'),
          serverTime: now,
        ),
        ServiceHealth.healthy,
      );
      expect(
        deriveMarketFreshness(
          providerHealth: ServiceHealth.healthy,
          updatedAt: DateTime.parse('2026-08-22T08:15:00Z'),
          serverTime: now,
        ),
        ServiceHealth.delayed,
      );
      expect(
        deriveMarketFreshness(
          providerHealth: ServiceHealth.healthy,
          updatedAt: DateTime.parse('2026-08-22T08:00:00Z'),
          serverTime: now,
        ),
        ServiceHealth.stale,
      );
      expect(
        deriveMarketFreshness(
          providerHealth: ServiceHealth.healthy,
          updatedAt: DateTime.parse('2026-08-22T08:19:00Z'),
          serverTime: now,
          fromCache: true,
        ),
        ServiceHealth.offline,
      );
    });

    test('maps locally served 24 hour volume', () {
      final ticker = mapTicker({
        'symbol': 'BTCUSDT',
        'lastPrice': '62180.00',
        'changePercent24h': '1.82',
        'volume24h': '1234567.89000000',
        'cachedAt': '2026-08-22T08:00:00Z',
      });

      expect(ticker.volume24h, '1234567.89000000');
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
