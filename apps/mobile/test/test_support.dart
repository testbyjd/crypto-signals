import 'package:crypto_signals/data/fixtures/fixture_data.dart';
import 'package:crypto_signals/data/models/models.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:crypto_signals/core/providers/repository_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

List<Override> testProviderOverrides({
  FixtureScenario scenario = FixtureScenario.normal,
  SignalCandleSeries? candleSeries,
  HomeData? homeData,
}) {
  return [
    marketDataStateProvider.overrideWith(
      (ref) async => buildFixtureHome(scenario: scenario).marketData,
    ),
    homeDataProvider.overrideWith((ref) async {
      if (scenario == FixtureScenario.error) {
        throw Exception('Unable to load home data in fixture mode.');
      }
      if (scenario == FixtureScenario.loading) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return homeData ?? buildFixtureHome(scenario: scenario);
    }),
    performanceProvider.overrideWith((ref, range) async {
      if (scenario == FixtureScenario.error) {
        throw Exception('Unable to load performance metrics.');
      }
      return buildFixturePerformance(range: range);
    }),
    signalDetailProvider.overrideWith(
      (ref, slug) async => fixtureSignalDetails[slug],
    ),
    signalCandlesProvider.overrideWith(
      (ref, slug) async =>
          candleSeries ?? buildFixtureSignalCandles(slug, scenario: scenario),
    ),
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
    legalContentProvider.overrideWith((ref) async => fixtureLegalContent),
    supportedInstrumentsProvider.overrideWith(
      (ref) async => fixtureSearchableInstruments,
    ),
    watchlistMarketItemsProvider.overrideWith(
      (ref) async => List.of(fixtureWatchlist),
    ),
  ];
}

Future<void> settleAsyncContent(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}
