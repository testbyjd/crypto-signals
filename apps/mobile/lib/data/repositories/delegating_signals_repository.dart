import '../fixtures/fixture_data.dart';
import '../models/enums.dart';
import '../models/models.dart';
import 'fixture_repository.dart';
import 'signals_repository.dart';

class DelegatingSignalsRepository implements SignalsRepository {
  DelegatingSignalsRepository({
    required FixtureRepository fixtureRepository,
    required SignalsRepository apiRepository,
    required bool Function() useFixtures,
  }) : _fixtureRepository = fixtureRepository,
       _apiRepository = apiRepository,
       _useFixtures = useFixtures;

  final FixtureRepository _fixtureRepository;
  final SignalsRepository _apiRepository;
  final bool Function() _useFixtures;

  SignalsRepository get _active =>
      _useFixtures() ? _fixtureRepository : _apiRepository;

  @override
  Future<MarketDataState> fetchMarketDataState({
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchMarketDataState(scenario: scenario);
  }

  @override
  Future<HomeData> fetchHome({
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchHome(scenario: scenario);
  }

  @override
  Future<List<SignalSummary>> fetchSignals({
    required FeedFilterStatus status,
    MarketType? marketType,
    SignalDirection? direction,
    RiskLevel? risk,
    String search = '',
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchSignals(
      status: status,
      marketType: marketType,
      direction: direction,
      risk: risk,
      search: search,
      scenario: scenario,
    );
  }

  @override
  Future<SignalDetail?> fetchSignalDetail(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchSignalDetail(slug, scenario: scenario);
  }

  @override
  Future<SignalCandleSeries> fetchSignalCandles(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchSignalCandles(slug, scenario: scenario);
  }

  @override
  Future<PerformanceMetrics> fetchPerformance({
    String range = '30d',
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchPerformance(range: range, scenario: scenario);
  }

  @override
  Future<List<Ticker>> fetchTickers(
    List<String> symbols, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchTickers(symbols, scenario: scenario);
  }

  @override
  Future<List<Instrument>> fetchSupportedInstruments({
    FixtureScenario scenario = FixtureScenario.normal,
  }) {
    return _active.fetchSupportedInstruments(scenario: scenario);
  }

  @override
  Future<LegalContent> fetchLegalContent() {
    if (_useFixtures()) {
      return Future.value(fixtureLegalContent);
    }
    return _apiRepository.fetchLegalContent();
  }
}
