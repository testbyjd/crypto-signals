import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/fixtures/fixture_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';
import 'signals_repository.dart';

class FixtureRepository implements SignalsRepository {
  const FixtureRepository();

  @override
  Future<MarketDataState> fetchMarketDataState({
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    return buildFixtureHome(scenario: scenario).marketData;
  }

  @override
  Future<HomeData> fetchHome({
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load home data in fixture mode.');
    }
    return buildFixtureHome(scenario: scenario);
  }

  @override
  Future<List<SignalSummary>> fetchSignals({
    required FeedFilterStatus status,
    MarketType? marketType,
    SignalDirection? direction,
    RiskLevel? risk,
    String search = '',
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load signals.');
    }
    return filterSignals(
      status: status,
      marketType: marketType,
      direction: direction,
      risk: risk,
      search: search,
    );
  }

  @override
  Future<SignalDetail?> fetchSignalDetail(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load signal detail.');
    }
    return fixtureSignalDetails[slug];
  }

  @override
  Future<SignalCandleSeries> fetchSignalCandles(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load candle data.');
    }
    return buildFixtureSignalCandles(slug, scenario: scenario);
  }

  @override
  Future<PerformanceMetrics> fetchPerformance({
    String range = '30d',
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load performance metrics.');
    }
    return buildFixturePerformance(range: range);
  }

  @override
  Future<List<Ticker>> fetchTickers(
    List<String> symbols, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load market tickers.');
    }
    final normalized = symbols.map((symbol) => symbol.toUpperCase()).toSet();
    return fixtureWatchlist
        .where((item) => normalized.contains(item.symbol))
        .map((item) {
          final instrument = fixtureSearchableInstruments.firstWhere(
            (candidate) => candidate.symbol == item.symbol,
          );
          return Ticker(
            marketSnapshot: fixtureMarketSnapshotFor(instrument),
            changePercent24h: item.changePercent24h,
            volume24h: item.volume24h,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<List<Instrument>> fetchSupportedInstruments({
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load supported instruments.');
    }
    return fixtureSearchableInstruments;
  }

  @override
  Future<LegalContent> fetchLegalContent() async {
    return fixtureLegalContent;
  }

  Future<void> _simulateLatency(FixtureScenario scenario) async {
    if (scenario == FixtureScenario.loading) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    }
  }
}

final fixtureRepositoryProvider = Provider<FixtureRepository>(
  (ref) => const FixtureRepository(),
);
