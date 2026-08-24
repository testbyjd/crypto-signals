import 'package:dio/dio.dart';

import '../../core/networking/api_client.dart';
import '../api/api_mappers.dart';
import '../db/app_database.dart';
import '../models/enums.dart';
import '../models/models.dart';
import 'signals_repository.dart';

class ApiSignalsRepository implements SignalsRepository {
  ApiSignalsRepository({
    required ApiClient apiClient,
    required AppDatabase database,
  }) : _apiClient = apiClient,
       _database = database;

  final ApiClient _apiClient;
  final AppDatabase _database;

  static const _bootstrapCacheKey = 'bootstrap';
  static const _homeCacheKey = 'home';
  static const _legalCacheKey = 'legal';
  static const _supportedInstrumentsCacheKey = 'supported-instruments';

  @override
  Future<MarketDataState> fetchMarketDataState({
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    try {
      final envelope = await _apiClient.getJson('/bootstrap');
      await _database.writeEntry(_bootstrapCacheKey, envelope);
      final bootstrap = unwrapData(envelope);
      final marketData = bootstrap['marketData'] as Map<String, dynamic>? ?? {};
      return mapMarketDataState(marketData);
    } catch (error) {
      if (!isNetworkFailure(error)) rethrow;
      final cached = await _database.readEntry(_bootstrapCacheKey);
      if (cached == null) {
        throw ApiException(
          'Unable to determine the market-data source.',
          cause: error,
        );
      }
      final bootstrap = unwrapData(cached);
      final marketData = bootstrap['marketData'] as Map<String, dynamic>? ?? {};
      return mapMarketDataState(marketData, fromCache: true);
    }
  }

  @override
  Future<HomeData> fetchHome({
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    try {
      final bootstrapEnvelope = await _apiClient.getJson('/bootstrap');
      final homeEnvelope = await _apiClient.getJson('/home');
      await _database.writeEntry(_bootstrapCacheKey, bootstrapEnvelope);
      await _database.writeEntry(_homeCacheKey, homeEnvelope);

      final bootstrap = unwrapData(bootstrapEnvelope);
      final home = unwrapData(homeEnvelope);
      DailyBrief? dailyBrief;
      if (bootstrap['dailyBrief'] is Map<String, dynamic>) {
        dailyBrief = mapDailyBrief(
          bootstrap['dailyBrief'] as Map<String, dynamic>,
        );
      }

      return mapHomeData(
        homeJson: home,
        bootstrapJson: bootstrap,
        dailyBrief: dailyBrief,
        serverTime: _serverTime(homeEnvelope) ?? _serverTime(bootstrapEnvelope),
      );
    } catch (error) {
      if (!isNetworkFailure(error)) {
        rethrow;
      }
      final cachedBootstrap = await _database.readEntry(_bootstrapCacheKey);
      final cachedHome = await _database.readEntry(_homeCacheKey);
      if (cachedBootstrap == null || cachedHome == null) {
        throw ApiException(
          'Unable to load home data while offline.',
          cause: error,
        );
      }
      return mapHomeData(
        homeJson: unwrapData(cachedHome),
        bootstrapJson: unwrapData(cachedBootstrap),
        fromCache: true,
      );
    }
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
    final cacheKey = _signalsCacheKey(
      status: status,
      marketType: marketType,
      direction: direction,
      risk: risk,
      search: search,
    );

    try {
      final envelope = await _apiClient.getJson(
        '/signals',
        queryParameters: {
          'status': _statusParam(status),
          if (marketType != null) 'market_type': marketType.name,
          if (direction != null) 'direction': direction.name,
          if (risk != null) 'risk': risk.name,
          if (search.isNotEmpty) 'search': search,
        },
      );
      await _database.writeEntry(cacheKey, envelope);
      return unwrapList(envelope).map(mapSignalSummary).toList();
    } catch (error) {
      if (!isNetworkFailure(error)) {
        rethrow;
      }
      final cached = await _database.readEntry(cacheKey);
      if (cached == null) {
        throw ApiException(
          'Unable to load signals while offline.',
          cause: error,
        );
      }
      return unwrapList(cached).map(mapSignalSummary).toList();
    }
  }

  @override
  Future<SignalDetail?> fetchSignalDetail(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    final cacheKey = 'signal:$slug';
    try {
      final envelope = await _apiClient.getJson('/signals/$slug');
      await _database.writeEntry(cacheKey, envelope);
      return mapSignalDetail(unwrapData(envelope));
    } catch (error) {
      if (error is DioException && error.response?.statusCode == 404) {
        return null;
      }
      if (!isNetworkFailure(error)) {
        rethrow;
      }
      final cached = await _database.readEntry(cacheKey);
      if (cached == null) {
        throw ApiException(
          'Unable to load signal detail while offline.',
          cause: error,
        );
      }
      return mapSignalDetail(unwrapData(cached));
    }
  }

  @override
  Future<SignalCandleSeries> fetchSignalCandles(
    String slug, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    final cacheKey = 'signal-candles:$slug';
    try {
      final envelope = await _apiClient.getJson('/signals/$slug/candles');
      await _database.writeEntry(cacheKey, envelope);
      return mapSignalCandleSeries(envelope);
    } catch (error) {
      if (!isNetworkFailure(error)) rethrow;
      final cached = await _database.readEntry(cacheKey);
      if (cached == null) {
        throw ApiException(
          'Candle data is unavailable while offline.',
          cause: error,
        );
      }
      return mapSignalCandleSeries(cached).asDeviceCache();
    }
  }

  @override
  Future<PerformanceMetrics> fetchPerformance({
    String range = '30d',
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    final cacheKey = 'performance:$range';
    try {
      final performanceEnvelope = await _apiClient.getJson(
        '/performance',
        queryParameters: {'range': range},
      );
      await _database.writeEntry(cacheKey, performanceEnvelope);
      return mapPerformanceMetrics(unwrapData(performanceEnvelope));
    } catch (error) {
      if (!isNetworkFailure(error)) {
        rethrow;
      }
      final cached = await _database.readEntry(cacheKey);
      if (cached == null) {
        throw ApiException(
          'Unable to load performance while offline.',
          cause: error,
        );
      }
      return mapPerformanceMetrics(unwrapData(cached));
    }
  }

  @override
  Future<List<Ticker>> fetchTickers(
    List<String> symbols, {
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    if (symbols.isEmpty) return const [];
    final normalized =
        symbols.map((symbol) => symbol.toUpperCase()).toSet().toList()..sort();
    final cacheKey = 'tickers:${normalized.join(',')}';
    try {
      final envelope = await _apiClient.getJson(
        '/markets/tickers',
        queryParameters: {'symbols': normalized.join(',')},
      );
      await _database.writeEntry(cacheKey, envelope);
      return unwrapList(envelope).map(mapTicker).toList(growable: false);
    } catch (error) {
      if (!isNetworkFailure(error)) rethrow;
      final cached = await _database.readEntry(cacheKey);
      if (cached == null) {
        throw ApiException(
          'Unable to load market tickers while offline.',
          cause: error,
        );
      }
      return unwrapList(cached).map(mapTicker).toList(growable: false);
    }
  }

  @override
  Future<List<Instrument>> fetchSupportedInstruments({
    FixtureScenario scenario = FixtureScenario.normal,
  }) async {
    try {
      final envelope = await _apiClient.getJson('/markets/instruments');
      await _database.writeEntry(_supportedInstrumentsCacheKey, envelope);
      return unwrapList(envelope).map(mapInstrument).toList(growable: false);
    } catch (error) {
      if (!isNetworkFailure(error)) rethrow;
      final cached = await _database.readEntry(_supportedInstrumentsCacheKey);
      if (cached == null) {
        throw ApiException(
          'Unable to load supported instruments while offline.',
          cause: error,
        );
      }
      return unwrapList(cached).map(mapInstrument).toList(growable: false);
    }
  }

  @override
  Future<LegalContent> fetchLegalContent() async {
    try {
      final envelope = await _apiClient.getJson('/content/legal');
      await _database.writeEntry(_legalCacheKey, envelope);
      return mapLegalContent(unwrapData(envelope));
    } catch (error) {
      if (!isNetworkFailure(error)) {
        rethrow;
      }
      final cached = await _database.readEntry(_legalCacheKey);
      if (cached == null) {
        throw ApiException(
          'Unable to load the required legal content while offline.',
          cause: error,
        );
      }
      return mapLegalContent(unwrapData(cached));
    }
  }

  String _statusParam(FeedFilterStatus status) => switch (status) {
    FeedFilterStatus.active => 'active',
    FeedFilterStatus.closed => 'closed',
    FeedFilterStatus.all => 'all',
  };

  DateTime? _serverTime(Map<String, dynamic> envelope) {
    final meta = envelope['meta'];
    if (meta is! Map<String, dynamic>) return null;
    final value = meta['serverTime'];
    if (value is! String || value.isEmpty) return null;
    return parseUtcTimestamp(value);
  }

  String _signalsCacheKey({
    required FeedFilterStatus status,
    MarketType? marketType,
    SignalDirection? direction,
    RiskLevel? risk,
    required String search,
  }) {
    return 'signals:${status.name}:${marketType?.name ?? 'all'}:'
        '${direction?.name ?? 'all'}:${risk?.name ?? 'all'}:$search';
  }
}
