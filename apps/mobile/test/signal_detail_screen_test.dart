import 'package:crypto_signals/core/providers/app_providers.dart';
import 'package:crypto_signals/core/theme/app_theme.dart';
import 'package:crypto_signals/core/widgets/common_widgets.dart';
import 'package:crypto_signals/core/widgets/candlestick_chart.dart';
import 'package:crypto_signals/core/widgets/financial_disclaimer_notice.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:crypto_signals/data/models/models.dart';
import 'package:crypto_signals/data/fixtures/fixture_data.dart';
import 'package:crypto_signals/features/signals/signal_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

void main() {
  testWidgets('signal detail renders fixture content', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'fixture_scenario': 'normal',
      'data_source_mode': 'fixture',
    });
    final prefs = await SharedPreferences.getInstance();

    // Render at a real phone size. The 800x600 default is not a device this
    // app targets, and the hero chart legitimately needs the taller viewport.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ...testProviderOverrides(),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const SignalDetailScreen(slug: 'btc-usdt-long-01j8btc001'),
        ),
      ),
    );
    await settleAsyncContent(tester);

    expect(find.byType(LoadingSkeleton), findsNothing);
    expect(find.text('Signal not found'), findsNothing);
    expect(find.text('BTC/USDT'), findsOneWidget);
    expect(find.byKey(const Key('signal-overview-essentials')), findsOneWidget);
    expect(find.text('ENTRY ZONE'), findsOneWidget);
    expect(find.text('TP1'), findsOneWidget);
    expect(find.text('STOP LOSS'), findsOneWidget);
    expect(find.byType(CandlestickChart), findsNothing);

    await tester.tap(find.text('Chart'));
    await settleAsyncContent(tester);
    expect(find.byType(CandlestickChart), findsOneWidget);
    expect(find.text('DEVELOPMENT CANDLES'), findsOneWidget);

    await tester.tap(find.text('Overview'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byType(CompactFinancialDisclaimerNotice),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    final compact = find.byType(CompactFinancialDisclaimerNotice);
    expect(compact, findsOneWidget);
    await tester.tap(compact);
    await tester.pumpAndSettle();
    final disclaimer = find.byType(FinancialDisclaimerNotice);
    expect(disclaimer, findsOneWidget);
    expect(
      tester.widget<FinancialDisclaimerNotice>(disclaimer).disclaimer,
      fixtureFinancialDisclaimer,
    );
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('History & transparency'),
      -260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('History & transparency'));
    await tester.pump();
    expect(find.text('HISTORY & TRANSPARENCY'), findsOneWidget);
    expect(find.textContaining('Breakout retest'), findsOneWidget);
  });

  testWidgets('incomplete OHLC range visibly falls back to setup diagram', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'fixture_scenario': 'normal',
      'data_source_mode': 'fixture',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final incomplete = SignalCandleSeries(
      candles: [
        OhlcvCandle(
          timestamp: DateTime.utc(2026, 8, 22, 0),
          open: '61000.00',
          high: '62000.00',
          low: '60500.00',
          close: '61500.00',
          volume: '1200.00',
        ),
      ],
      interval: '4h',
      lastPrice: '61500.00',
      lastPriceAt: DateTime.utc(2026, 8, 22, 0),
      available: true,
      complete: false,
      expectedCandleCount: 2,
      missingCandleCount: 1,
      gaps: [
        CandleGap(
          from: DateTime.utc(2026, 8, 22, 4),
          to: DateTime.utc(2026, 8, 22, 4),
          missingCandleCount: 1,
        ),
      ],
      provider: 'test-provider',
      developmentProvider: false,
      freshness: CandleFreshness.fresh,
      source: 'provider',
      fetchedAt: DateTime.utc(2026, 8, 22, 8),
      cachedAt: DateTime.utc(2026, 8, 22, 8),
      message: 'Missing candle was not filled.',
      marketSnapshot: MarketSnapshot(
        provider: 'test-provider',
        source: 'provider',
        symbol: 'BTCUSDT',
        exchange: 'Binance',
        timeframe: '4H',
        price: '61500.00',
        asOf: DateTime.utc(2026, 8, 22, 8),
        freshness: CandleFreshness.fresh,
        developmentData: false,
      ),
      reconciliationStatus: 'quote_newer_than_candle',
      reconciliationReason:
          'The header quote is newer than the latest candle close.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ...testProviderOverrides(candleSeries: incomplete),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const SignalDetailScreen(slug: 'btc-usdt-long-01j8btc001'),
        ),
      ),
    );
    await settleAsyncContent(tester);

    await tester.tap(find.text('Chart'));
    await settleAsyncContent(tester);
    expect(find.text('OHLC RANGE INCOMPLETE'), findsOneWidget);
    expect(find.byType(CandlestickChart), findsNothing);
    expect(find.textContaining('Gaps were not filled'), findsOneWidget);
  });
}
