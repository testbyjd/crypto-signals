import 'package:crypto_signals/core/notifications/push_notification_service.dart';
import 'package:crypto_signals/data/api/api_mappers.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('API mappers', () {
    test('maps performance exclusions note from API payload', () {
      const note =
          'Headline performance is calculated without leverage. Fees excluded.';
      const disclaimer = 'Backend-provided disclaimer test value.';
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
        'unclassifiedPublishedCount': 0,
        'unclassifiedClosedCount': 0,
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
        'marketTypeSegments': [
          {
            'range': '30d',
            'rangeStart': '2026-07-23T08:00:00Z',
            'rangeEnd': '2026-08-22T08:00:00Z',
            'marketType': 'SPOT',
            'sampleSize': 1,
            'publishedCount': 1,
            'triggeredCount': 1,
            'completedCount': 1,
            'minimumCompletedSetups': 5,
            'sufficientData': false,
            'wins': 1,
            'losses': 0,
            'confirmedLosses': 0,
            'expired': 0,
            'cancelled': 0,
            'notTriggered': 0,
            'ambiguous': 0,
            'outcomeDistribution': {
              'WIN': 1,
              'LOSS': 0,
              'AMBIGUOUS': 0,
              'EXPIRED': 0,
              'CANCELLED': 0,
              'NOT_TRIGGERED': 0,
            },
            'winRate': '1.0000',
            'averageReturn': '2.5000',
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
            ],
            'methodologyVersion': '1.0',
            'exclusionsNote': note,
          },
        ],
        'methodologyVersion': '1.0',
        'exclusionsNote': note,
        'financialDisclaimer': disclaimer,
      });

      expect(metrics.exclusionsNote, note);
      expect(metrics.financialDisclaimer, disclaimer);
      expect(metrics.closedRecords, hasLength(2));
      expect(metrics.returnRecords, hasLength(2));
      expect(metrics.closedRecords.first.marketType, MarketType.spot);
      expect(metrics.marketTypeSegments, hasLength(1));
      expect(metrics.marketTypeSegments.first.minimumCompletedSetups, 5);
      expect(metrics.marketTypeSegments.first.sufficientData, isFalse);
      expect(metrics.marketTypeSegments.first.closedRecords, hasLength(1));
    });

    test('maps the canonical disclaimer from legal content', () {
      const disclaimer = 'Backend-provided disclaimer test value.';
      final legal = mapLegalContent({
        'privacyPolicyUrl': 'https://example.com/privacy',
        'riskDisclosureUrl': 'https://example.com/risk',
        'performanceUrl': 'https://example.com/performance',
        'supportUrl': 'https://example.com/support',
        'supportEmail': 'support@example.com',
        'financialDisclaimer': disclaimer,
      });

      expect(legal.financialDisclaimer, disclaimer);
    });

    test('maps the canonical disclaimer from signal detail', () {
      const disclaimer = 'Backend-provided disclaimer test value.';
      final detail = mapSignalDetail({
        'id': 'signal-id',
        'slug': 'btc-usdt-test',
        'instrument': {
          'symbol': 'BTCUSDT',
          'exchange': 'Binance',
          'marketType': 'SPOT',
        },
        'direction': 'LONG',
        'status': 'ACTIVE_NOT_TRIGGERED',
        'entryZone': {'min': '60000.00', 'max': '61000.00'},
        'stopLoss': '59000.00',
        'nearestTarget': '63000.00',
        'riskLevel': 'MEDIUM',
        'timeframe': '4H',
        'publishedAt': '2026-08-22T08:00:00Z',
        'expiresAt': '2026-08-24T08:00:00Z',
        'financialDisclaimer': disclaimer,
      });

      expect(detail.financialDisclaimer, disclaimer);
    });

    test('does not fabricate a missing performance market type', () {
      final record = mapPerformanceClosedRecord({
        'slug': 'legacy-record',
        'pairLabel': 'BTC/USDT',
        'direction': 'LONG',
        'marketType': null,
        'outcome': 'WIN',
        'closedAt': '2026-08-22T08:00:00Z',
        'normalizedReturn': '1.0000',
      });

      expect(record.marketType, isNull);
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

    test('maps complete OHLCV and freshness metadata without filling gaps', () {
      final series = mapSignalCandleSeries({
        'data': {
          'interval': '4h',
          'lastPrice': '61550.00',
          'lastPriceAt': '2026-08-22T08:00:00Z',
          'candles': [
            {
              'timestamp': '2026-08-22T04:00:00Z',
              'open': '61000.00',
              'high': '61600.00',
              'low': '60800.00',
              'close': '61550.00',
              'volume': '1200.00',
            },
          ],
        },
        'meta': {
          'provider': 'provider-a',
          'developmentProvider': false,
          'availability': 'available',
          'freshness': {
            'status': 'fresh',
            'source': 'provider',
            'fetchedAt': '2026-08-22T08:01:00Z',
            'cachedAt': '2026-08-22T08:01:00Z',
          },
          'completeness': {
            'complete': false,
            'expectedCandleCount': 2,
            'returnedCandleCount': 1,
            'missingCandleCount': 1,
            'gaps': [
              {
                'from': '2026-08-22T08:00:00Z',
                'to': '2026-08-22T08:00:00Z',
                'missingCandleCount': 1,
              },
            ],
          },
        },
      });

      expect(series.candles, hasLength(1));
      expect(series.complete, isFalse);
      expect(series.missingCandleCount, 1);
      expect(series.gaps, hasLength(1));
      expect(series.canRenderCandles, isFalse);
    });

    test('refuses to chart an undeclared timestamp gap', () {
      final series = mapSignalCandleSeries({
        'data': {
          'interval': '4h',
          'lastPrice': '61700.00',
          'lastPriceAt': '2026-08-22T12:00:00Z',
          'candles': [
            {
              'timestamp': '2026-08-22T04:00:00Z',
              'open': '61000.00',
              'high': '61600.00',
              'low': '60800.00',
              'close': '61550.00',
              'volume': '1200.00',
            },
            {
              'timestamp': '2026-08-22T12:00:00Z',
              'open': '61550.00',
              'high': '61800.00',
              'low': '61400.00',
              'close': '61700.00',
              'volume': '1300.00',
            },
          ],
        },
        'meta': {
          'provider': 'provider-a',
          'developmentProvider': false,
          'availability': 'available',
          'freshness': {'status': 'fresh', 'source': 'provider'},
          'completeness': {
            'complete': true,
            'expectedCandleCount': 2,
            'returnedCandleCount': 2,
            'missingCandleCount': 0,
            'gaps': [],
          },
        },
      });

      expect(series.canRenderCandles, isFalse);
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
