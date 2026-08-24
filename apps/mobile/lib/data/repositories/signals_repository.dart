import '../../data/models/enums.dart';
import '../../data/models/models.dart';

enum DataSourceMode {
  api('Server API'),
  fixture('Local fixtures');

  const DataSourceMode(this.label);

  final String label;
}

abstract class SignalsRepository {
  Future<MarketDataState> fetchMarketDataState({
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<HomeData> fetchHome({
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<List<SignalSummary>> fetchSignals({
    required FeedFilterStatus status,
    MarketType? marketType,
    SignalDirection? direction,
    RiskLevel? risk,
    String search = '',
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<SignalDetail?> fetchSignalDetail(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<SignalCandleSeries> fetchSignalCandles(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<PerformanceMetrics> fetchPerformance({
    String range = '30d',
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<List<Ticker>> fetchTickers(
    List<String> symbols, {
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<List<Instrument>> fetchSupportedInstruments({
    FixtureScenario scenario = FixtureScenario.normal,
  });

  Future<LegalContent> fetchLegalContent();
}

class CachedReadResult<T> {
  const CachedReadResult({required this.data, required this.fromCache});

  final T data;
  final bool fromCache;
}
