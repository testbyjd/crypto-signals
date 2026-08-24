import 'package:crypto_signals/app/app.dart';
import 'package:crypto_signals/core/providers/app_providers.dart';
import 'package:crypto_signals/core/theme/app_theme.dart';
import 'package:crypto_signals/core/widgets/candlestick_chart.dart';
import 'package:crypto_signals/core/widgets/common_widgets.dart';
import 'package:crypto_signals/core/widgets/metric_charts.dart';
import 'package:crypto_signals/core/widgets/financial_disclaimer_notice.dart';
import 'package:crypto_signals/core/widgets/signal_widgets.dart';
import 'package:crypto_signals/data/fixtures/fixture_data.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:crypto_signals/data/models/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

Future<void> pumpTestApp(
  WidgetTester tester, {
  bool onboardingCompleted = true,
  FixtureScenario scenario = FixtureScenario.normal,
  Size surfaceSize = const Size(390, 844),
  double textScaleFactor = 1,
  HomeData? homeData,
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_completed': onboardingCompleted,
    'fixture_scenario': scenario.name,
  });
  final prefs = await SharedPreferences.getInstance();

  await tester.binding.setSurfaceSize(surfaceSize);
  tester.platformDispatcher.textScaleFactorTestValue = textScaleFactor;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ...testProviderOverrides(scenario: scenario, homeData: homeData),
      ],
      child: const CryptoSignalsApp(),
    ),
  );
  await settleAsyncContent(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Stage 1 navigation', () {
    testWidgets('onboarding renders factual copy', (tester) async {
      await pumpTestApp(tester, onboardingCompleted: false);
      expect(find.textContaining('Timestamped setups'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await _expectApiDisclaimer(tester);
    });

    testWidgets('bottom navigation reaches major tabs', (tester) async {
      await pumpTestApp(tester);

      expect(find.text('Latest active signal'), findsOneWidget);
      expect(find.byKey(const Key('home-latest-signal')), findsOneWidget);
      expect(find.text('BINANCE · SPOT · 1H'), findsOneWidget);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);
      expect(find.textContaining('DEV · LIVE'), findsOneWidget);
      expect(find.text('LIVE'), findsNothing);
      expect(find.text('SETTINGS'), findsNothing);

      await tester.tap(find.byIcon(Icons.list_alt_outlined));
      await settleAsyncContent(tester);
      expect(find.text('Filters'), findsOneWidget);
      expect(find.textContaining('Search pair'), findsNothing);
      await tester.tap(find.byTooltip('Search signals'));
      await tester.pump();
      expect(find.textContaining('Search pair'), findsOneWidget);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.insights_outlined));
      await settleAsyncContent(tester);
      expect(find.textContaining('COMPLETED n='), findsOneWidget);
      expect(find.byType(PerformanceCurve), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Detailed analytics'),
        260,
        scrollable: _verticalScrollable(),
      );
      await tester.tap(find.text('Detailed analytics'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(OutcomeBar),
        260,
        scrollable: _verticalScrollable(),
      );
      expect(find.byType(OutcomeBar), findsOneWidget);

      await tester.tap(find.byIcon(Icons.star_outline));
      await settleAsyncContent(tester);
      expect(find.text('BTC/USDT'), findsWidgets);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);

      await tester.tap(find.byTooltip('Settings'));
      await settleAsyncContent(tester);
      expect(find.text('Delete device data'), findsOneWidget);
      await _expectApiDisclaimer(tester);
    });

    testWidgets('signal detail opens from signals feed', (tester) async {
      await pumpTestApp(tester);

      await tester.tap(find.text('View all'));
      await settleAsyncContent(tester);
      await tester.tap(find.byType(SignalCard).first);
      await settleAsyncContent(tester);

      expect(find.text('Signal detail'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(
        find.byKey(const Key('signal-overview-essentials')),
        findsOneWidget,
      );
      expect(find.byType(PerformanceCurve), findsNothing);
      await tester.tap(find.text('Chart'));
      await settleAsyncContent(tester);
      expect(find.byType(CandlestickChart), findsOneWidget);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);
    });

    testWidgets('Home renders at most three active signal cards', (
      tester,
    ) async {
      final base = buildFixtureHome();
      final homeWithFiveSignals = HomeData(
        serviceHealth: base.serviceHealth,
        serviceMessage: base.serviceMessage,
        marketState: base.marketState,
        marketUpdatedAt: base.marketUpdatedAt,
        tickers: base.tickers,
        activeSignals: fixtureSignalSummaries.take(5).toList(),
        dailyBrief: base.dailyBrief,
        recentOutcomes: base.recentOutcomes,
        watchlistMovers: base.watchlistMovers,
        marketData: base.marketData,
      );

      await pumpTestApp(
        tester,
        surfaceSize: const Size(390, 2400),
        homeData: homeWithFiveSignals,
      );

      expect(find.byType(SignalCard), findsNWidgets(3));
      expect(find.text('Market pulse'), findsOneWidget);
      expect(find.text('View all'), findsOneWidget);
    });
  });

  group('Fixture scenario states', () {
    testWidgets('error scenario shows retry UI on home', (tester) async {
      await pumpTestApp(tester, scenario: FixtureScenario.error);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('offline scenario shows cached banner', (tester) async {
      await pumpTestApp(tester, scenario: FixtureScenario.offline);
      expect(find.textContaining('cached data'), findsOneWidget);
    });

    testWidgets('empty active scenario keeps home useful', (tester) async {
      await pumpTestApp(tester, scenario: FixtureScenario.emptyActive);
      expect(find.text('No active setups right now'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('More market insights'),
        200,
        scrollable: _verticalScrollable(),
      );
      await tester.tap(find.text('More market insights'));
      await tester.pumpAndSettle();
      expect(find.text('DAILY BRIEF'), findsOneWidget);
    });
  });

  group('Accessibility basics', () {
    testWidgets('signal card exposes semantic label', (tester) async {
      await pumpTestApp(tester);
      // Home promotes the latest setup, while the feed keeps the complete
      // quick-decision card list.
      await tester.tap(find.text('View all'));
      await settleAsyncContent(tester);
      // Assert the shape of the label, not which pair happens to sort first:
      // a screen reader must hear the pair and the direction on every card.
      final semantics = tester.getSemantics(find.byType(SignalCard).first);
      expect(semantics.label, contains('/USDT'));
      expect(semantics.label, anyOf(contains('Long'), contains('Short')));
      expect(semantics.label, contains('market type'));
      expect(semantics.label, contains('timeframe'));
    });

    testWidgets('Add Pair uses the supported instrument provider', (
      tester,
    ) async {
      await pumpTestApp(tester);

      await tester.tap(find.byIcon(Icons.star_outline));
      await settleAsyncContent(tester);
      await tester.tap(find.byTooltip('Add pair'));
      await tester.pumpAndSettle();

      expect(find.text('ADD A MARKET'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'LINK');
      await tester.pump();
      expect(find.text('LINK/USDT'), findsWidgets);
      expect(find.text('Binance · Spot'), findsWidgets);
    });

    testWidgets('performance curve has a scalable designed empty state', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(18),
              child: PerformanceCurveEmptyState(),
            ),
          ),
        ),
      );

      expect(find.text('NO CLOSED RETURN RECORDS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final testCase in [
      ('compact Android phone', const Size(360, 800), 1.3),
      ('large text Android phone', const Size(412, 915), 2.0),
    ]) {
      testWidgets('${testCase.$1} has no card or navigation overflow', (
        tester,
      ) async {
        final previousErrorHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          debugPrint(details.toString());
          previousErrorHandler?.call(details);
        };
        addTearDown(() => FlutterError.onError = previousErrorHandler);
        await pumpTestApp(
          tester,
          surfaceSize: testCase.$2,
          textScaleFactor: testCase.$3,
        );
        await _expectScrollableHasNoLayoutExceptions(tester);

        await tester.tap(find.byIcon(Icons.list_alt_outlined));
        await settleAsyncContent(tester);
        await _expectScrollableHasNoLayoutExceptions(tester);
        final signalsScrollable = _verticalScrollable();
        tester.state<ScrollableState>(signalsScrollable).position.jumpTo(0);
        await tester.pump();
        expect(
          find.byKey(const Key('signals-first-card')).hitTestable(),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('signals-first-card')));
        await settleAsyncContent(tester);
        expect(find.text('Signal detail'), findsOneWidget);
        await _expectScrollableHasNoLayoutExceptions(tester);

        await tester.tap(find.byIcon(Icons.insights_outlined));
        await settleAsyncContent(tester);
        await _expectScrollableHasNoLayoutExceptions(tester);

        await tester.tap(find.byIcon(Icons.star_outline));
        await settleAsyncContent(tester);
        await _expectScrollableHasNoLayoutExceptions(tester);
      });
    }

    testWidgets('critical default content is in the 360x800 first viewport', (
      tester,
    ) async {
      await pumpTestApp(tester, surfaceSize: const Size(360, 800));

      expect(
        find.byKey(const Key('home-latest-signal')).hitTestable(),
        findsOneWidget,
      );

      await tester.tap(find.byIcon(Icons.list_alt_outlined));
      await settleAsyncContent(tester);
      expect(
        find.byKey(const Key('signals-first-card')).hitTestable(),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('signals-first-card')));
      await settleAsyncContent(tester);
      expect(
        find.byKey(const Key('signal-overview-essentials')),
        findsOneWidget,
      );
      expect(find.text('CURRENT PRICE').hitTestable(), findsOneWidget);
      expect(find.text('Published').hitTestable(), findsOneWidget);
      expect(find.text('ENTRY ZONE').hitTestable(), findsOneWidget);
      expect(find.text('TP1').hitTestable(), findsOneWidget);
      expect(find.text('STOP LOSS').hitTestable(), findsOneWidget);

      await tester.tap(find.byIcon(Icons.star_outline));
      await settleAsyncContent(tester);
      for (final pair in ['BTC/USDT', 'ETH/USDT', 'SOL/USDT', 'LINK/USDT']) {
        expect(find.text(pair).hitTestable(), findsOneWidget);
      }
      final watchlistSemantics = tester.getSemantics(
        find.byType(AppCard).first,
      );
      expect(watchlistSemantics.label, contains('24 hour change'));
      expect(watchlistSemantics.label, contains('price alert'));
    });

    testWidgets('advanced sections stay reachable by labelled actions', (
      tester,
    ) async {
      await pumpTestApp(tester);

      await tester.scrollUntilVisible(
        find.text('More market insights'),
        260,
        scrollable: _verticalScrollable(),
      );
      await tester.tap(find.text('More market insights'));
      await tester.pumpAndSettle();
      expect(find.text('DAILY BRIEF'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.list_alt_outlined));
      await settleAsyncContent(tester);
      await tester.tap(find.byKey(const Key('signals-filters-button')));
      await tester.pumpAndSettle();
      expect(find.text('FILTER SIGNALS'), findsOneWidget);
      expect(find.text('Market'), findsOneWidget);
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('signals-first-card')));
      await settleAsyncContent(tester);
      final history = find.byKey(const ValueKey('signal-section-history'));
      await tester.ensureVisible(history);
      await tester.pumpAndSettle();
      expect(history.hitTestable(), findsOneWidget);
      await tester.tap(history);
      await tester.pump();
      expect(find.text('HISTORY & TRANSPARENCY'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Immutable public ID'),
        360,
        scrollable: _verticalScrollable(),
      );
      expect(find.textContaining('Immutable public ID'), findsOneWidget);
    });
  });
}

Future<void> _expectApiDisclaimer(WidgetTester tester) async {
  // The notice renders once the legal content provider resolves; asserting
  // before that catches the loading card instead.
  await settleAsyncContent(tester);
  final finder = find.byType(FinancialDisclaimerNotice);
  if (finder.evaluate().isEmpty) {
    // The notice sits low in a lazy list, so it is not built until scrolled to.
    await tester.scrollUntilVisible(
      finder,
      320,
      scrollable: _verticalScrollable(),
    );
    await settleAsyncContent(tester);
  }
  expect(finder, findsOneWidget);
  expect(
    tester.widget<FinancialDisclaimerNotice>(finder).disclaimer,
    fixtureFinancialDisclaimer,
  );
}

Future<void> _expectScrollableHasNoLayoutExceptions(WidgetTester tester) async {
  _expectNoLayoutException(tester);
  final scrollable = _verticalScrollable();
  for (var index = 0; index < 14; index++) {
    final state = tester.state<ScrollableState>(scrollable);
    if (state.position.pixels >= state.position.maxScrollExtent) break;
    await tester.drag(scrollable, const Offset(0, -480));
    await tester.pump();
    _expectNoLayoutException(tester);
  }
}

Finder _verticalScrollable() {
  return find
      .byWidgetPredicate(
        (widget) =>
            widget is Scrollable &&
            (widget.axisDirection == AxisDirection.down ||
                widget.axisDirection == AxisDirection.up),
      )
      .hitTestable()
      .first;
}

void _expectNoLayoutException(WidgetTester tester) {
  final exception = tester.takeException();
  if (exception is FlutterError) {
    fail(exception.toStringDeep());
  }
  expect(exception, isNull);
}
