import 'package:crypto_signals/app/app.dart';
import 'package:crypto_signals/core/providers/app_providers.dart';
import 'package:crypto_signals/core/theme/app_theme.dart';
import 'package:crypto_signals/core/widgets/metric_charts.dart';
import 'package:crypto_signals/core/widgets/financial_disclaimer_notice.dart';
import 'package:crypto_signals/core/widgets/signal_widgets.dart';
import 'package:crypto_signals/data/fixtures/fixture_data.dart';
import 'package:crypto_signals/data/models/enums.dart';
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
        ...testProviderOverrides(scenario: scenario),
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

      expect(find.text('Market state'), findsOneWidget);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);
      expect(find.textContaining('DEV · LIVE'), findsOneWidget);
      expect(find.text('LIVE'), findsNothing);
      await _expectApiDisclaimer(tester);

      await tester.tap(find.byIcon(Icons.list_alt_outlined));
      await settleAsyncContent(tester);
      expect(find.textContaining('Search pair'), findsOneWidget);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);
      await _expectApiDisclaimer(tester);

      await tester.tap(find.byIcon(Icons.insights_outlined));
      await settleAsyncContent(tester);
      expect(find.text('Triggered signals'), findsOneWidget);
      expect(find.byType(PerformanceCurve), findsOneWidget);
      await _expectApiDisclaimer(tester);
      await tester.scrollUntilVisible(
        find.byType(OutcomeBar),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(OutcomeBar), findsOneWidget);

      await tester.tap(find.byIcon(Icons.star_outline));
      await settleAsyncContent(tester);
      expect(find.text('BTC/USDT'), findsWidgets);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.settings_outlined));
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
      expect(find.text('Setup levels'), findsOneWidget);
      expect(find.textContaining('DEVELOPMENT DATA'), findsOneWidget);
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
        find.text('Daily brief'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Daily brief'), findsOneWidget);
    });
  });

  group('Accessibility basics', () {
    testWidgets('signal card exposes semantic label', (tester) async {
      await pumpTestApp(tester);
      // Home now promotes the first active setup into the featured chart, so
      // the plain cards live on the Signals feed.
      await tester.tap(find.text('View all'));
      await settleAsyncContent(tester);
      // Assert the shape of the label, not which pair happens to sort first:
      // a screen reader must hear the pair and the direction on every card.
      final semantics = tester.getSemantics(find.byType(SignalCard).first);
      expect(semantics.label, contains('/USDT'));
      expect(semantics.label, anyOf(contains('Long'), contains('Short')));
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
      testWidgets(
        '${testCase.$1} has no card or navigation overflow',
        (tester) async {
          await pumpTestApp(
            tester,
            surfaceSize: testCase.$2,
            textScaleFactor: testCase.$3,
          );
          await _expectScrollableHasNoLayoutExceptions(tester);

          await tester.tap(find.byIcon(Icons.insights_outlined));
          await settleAsyncContent(tester);
          await _expectScrollableHasNoLayoutExceptions(tester);

          await tester.tap(find.byIcon(Icons.star_outline));
          await settleAsyncContent(tester);
          await _expectScrollableHasNoLayoutExceptions(tester);
        },
      );
    }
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
      scrollable: find.byType(Scrollable).first,
    );
    await settleAsyncContent(tester);
  }
  expect(finder, findsOneWidget);
  expect(
    tester.widget<FinancialDisclaimerNotice>(finder).disclaimer,
    fixtureFinancialDisclaimer,
  );
}

Future<void> _expectScrollableHasNoLayoutExceptions(
  WidgetTester tester,
) async {
  expect(tester.takeException(), isNull);
  final scrollable = find.byType(Scrollable).first;
  for (var index = 0; index < 14; index++) {
    final state = tester.state<ScrollableState>(scrollable);
    if (state.position.pixels >= state.position.maxScrollExtent) break;
    await tester.drag(scrollable, const Offset(0, -480));
    await tester.pump();
    expect(tester.takeException(), isNull);
  }
}
