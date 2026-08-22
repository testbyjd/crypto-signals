import 'package:crypto_signals/app/app.dart';
import 'package:crypto_signals/core/providers/app_providers.dart';
import 'package:crypto_signals/core/widgets/signal_widgets.dart';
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
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_completed': onboardingCompleted,
    'fixture_scenario': scenario.name,
  });
  final prefs = await SharedPreferences.getInstance();

  await tester.binding.setSurfaceSize(surfaceSize);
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
    });

    testWidgets('bottom navigation reaches major tabs', (tester) async {
      await pumpTestApp(tester);

      expect(find.text('Market state'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.list_alt_outlined));
      await settleAsyncContent(tester);
      expect(find.textContaining('Search pair'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.insights_outlined));
      await settleAsyncContent(tester);
      expect(find.text('Triggered signals'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.star_outline));
      await settleAsyncContent(tester);
      expect(find.text('BTC/USDT'), findsWidgets);

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await settleAsyncContent(tester);
      expect(find.text('Delete device data'), findsOneWidget);
    });

    testWidgets('signal detail opens from signals feed', (tester) async {
      await pumpTestApp(tester);

      await tester.tap(find.text('View all'));
      await settleAsyncContent(tester);
      await tester.tap(find.byType(SignalCard).first);
      await settleAsyncContent(tester);

      expect(find.text('Signal detail'), findsOneWidget);
      expect(find.text('Setup levels'), findsOneWidget);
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
  });
}
