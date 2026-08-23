import 'package:crypto_signals/core/theme/app_theme.dart';
import 'package:crypto_signals/core/widgets/candlestick_chart.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:crypto_signals/data/models/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final cases = [
    (
      'long narrow range at 360x800',
      const Size(360, 800),
      1.6,
      SignalDirection.long,
      '3420.00',
      '3460.00',
    ),
    (
      'short high-precision range at 412x915',
      const Size(412, 915),
      2.0,
      SignalDirection.short,
      '3440.12345678',
      '3440.12345679',
    ),
    (
      'long wide range with large text at 360x800',
      const Size(360, 800),
      2.0,
      SignalDirection.long,
      '0.00001234',
      '123456.12345678',
    ),
  ];

  for (final testCase in cases) {
    testWidgets('${testCase.$1} keeps entry label outside the plot', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(testCase.$2);
      tester.platformDispatcher.textScaleFactorTestValue = testCase.$3;
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final signal = _signal(
        direction: testCase.$4,
        entryMin: testCase.$5,
        entryMax: testCase.$6,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: CandlestickChart(
                signal: signal,
                targets: const [SignalTarget(sequence: 1, price: '3500.00')],
                series: _series(signal),
                timestampMarkers: const [],
                height: 258,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final label = find.byKey(const ValueKey('entry-zone-chart-label'));
      final plot = find.byKey(const ValueKey('candlestick-plot'));
      expect(label, findsOneWidget);
      expect(plot, findsOneWidget);
      final labelRect = tester.getRect(label);
      final plotRect = tester.getRect(plot);
      expect(labelRect.bottom, lessThanOrEqualTo(plotRect.top));
      expect(labelRect.left, greaterThanOrEqualTo(0));
      expect(labelRect.right, lessThanOrEqualTo(testCase.$2.width));
      expect(tester.takeException(), isNull);
    });
  }
}

SignalSummary _signal({
  required SignalDirection direction,
  required String entryMin,
  required String entryMax,
}) {
  return SignalSummary(
    id: 'entry-label-test',
    slug: 'entry-label-test',
    instrument: const Instrument(
      symbol: 'ETHUSDT',
      exchange: 'Binance',
      marketType: MarketType.futures,
      baseAsset: 'ETH',
      quoteAsset: 'USDT',
    ),
    direction: direction,
    status: SignalStatus.published,
    entryMin: entryMin,
    entryMax: entryMax,
    stopLoss: '3300.00',
    nearestTarget: '3500.00',
    riskLevel: RiskLevel.medium,
    timeframe: '1H',
    publishedAt: DateTime.utc(2026, 8, 22),
    expiresAt: DateTime.utc(2026, 8, 24),
  );
}

SignalCandleSeries _series(SignalSummary signal) {
  final candles = List.generate(16, (index) {
    final open = 3380 + index * 3.0;
    final close = open + (index.isEven ? 8 : -5);
    return OhlcvCandle(
      timestamp: DateTime.utc(2026, 8, 22, index),
      open: open.toStringAsFixed(2),
      high: (open > close ? open + 10 : close + 10).toStringAsFixed(2),
      low: (open < close ? open - 10 : close - 10).toStringAsFixed(2),
      close: close.toStringAsFixed(2),
      volume: '${1200 + index}',
    );
  });
  final snapshot = MarketSnapshot(
    provider: 'test-provider',
    source: 'provider',
    symbol: signal.instrument.symbol,
    exchange: signal.instrument.exchange,
    timeframe: signal.timeframe,
    price: candles.last.close,
    asOf: DateTime.utc(2026, 8, 22, 16),
    freshness: CandleFreshness.fresh,
    developmentData: false,
  );
  return SignalCandleSeries(
    candles: candles,
    interval: '1h',
    lastPrice: snapshot.price,
    lastPriceAt: snapshot.asOf,
    available: true,
    complete: true,
    expectedCandleCount: candles.length,
    missingCandleCount: 0,
    gaps: const [],
    provider: snapshot.provider,
    developmentProvider: false,
    freshness: CandleFreshness.fresh,
    source: 'provider',
    fetchedAt: snapshot.asOf,
    cachedAt: snapshot.asOf,
    message: null,
    marketSnapshot: snapshot,
    reconciliationStatus: 'matched',
    reconciliationReason:
        'The header quote matches the latest candle close.',
  );
}
