import 'package:crypto_signals/data/fixtures/fixture_data.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:crypto_signals/data/repositories/fixture_repository.dart';
import 'package:crypto_signals/features/signals/signals_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

List<Override> testProviderOverrides({
  FixtureScenario scenario = FixtureScenario.normal,
}) {
  return [
    homeDataProvider.overrideWith((ref) async {
      if (scenario == FixtureScenario.error) {
        throw Exception('Unable to load home data in fixture mode.');
      }
      if (scenario == FixtureScenario.loading) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return buildFixtureHome(scenario: scenario);
    }),
    performanceProvider.overrideWith((ref, range) async {
      if (scenario == FixtureScenario.error) {
        throw Exception('Unable to load performance metrics.');
      }
      return buildFixturePerformance(range: range);
    }),
    signalDetailProvider.overrideWith((ref, slug) => fixtureSignalDetails[slug]),
    signalsFeedProvider.overrideWith((ref, filters) async {
      if (scenario == FixtureScenario.error) {
        throw Exception('Unable to load signals.');
      }
      return filterSignals(
        status: filters.status,
        marketType: filters.marketType,
        direction: filters.direction,
        risk: filters.risk,
        search: filters.search,
      );
    }),
  ];
}

Future<void> settleAsyncContent(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}
