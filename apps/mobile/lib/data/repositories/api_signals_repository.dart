import 'package:dio/dio.dart';

import '../../core/networking/api_client.dart';
import '../api/api_mappers.dart';
import '../db/app_database.dart';
import '../fixtures/fixture_data.dart';
import '../models/enums.dart';
import '../models/models.dart';
import 'signals_repository.dart';

class ApiSignalsRepository implements SignalsRepository {
  ApiSignalsRepository({
    required ApiClient apiClient,
    required AppDatabase database,
  })  : _apiClient = apiClient,
        _database = database;

  final ApiClient _apiClient;
  final AppDatabase _database;

  static const _bootstrapCacheKey = 'bootstrap';
  static const _homeCacheKey = 'home';
  static const _legalCacheKey = 'legal';

  @override
  Future<HomeData> fetchHome({FixtureScenario scenario = FixtureScenario.normal}) async {
    try {
      final bootstrapEnvelope = await _apiClient.getJson('/bootstrap');
      final homeEnvelope = await _apiClient.getJson('/home');
      await _database.writeEntry(_bootstrapCacheKey, bootstrapEnvelope);
      await _database.writeEntry(_homeCacheKey, homeEnvelope);

      final bootstrap = unwrapData(bootstrapEnvelope);
      final home = unwrapData(homeEnvelope);
      DailyBrief? dailyBrief;
      if (bootstrap['dailyBrief'] is Map<String, dynamic>) {
        dailyBrief = mapDailyBrief(bootstrap['dailyBrief'] as Map<String, dynamic>);
      }

      return mapHomeData(
        homeJson: home,
        bootstrapJson: bootstrap,
        dailyBrief: dailyBrief,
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
        throw ApiException('Unable to load signals while offline.', cause: error);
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
        throw ApiException('Unable to load signal detail while offline.', cause: error);
      }
      return mapSignalDetail(unwrapData(cached));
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
      final closedEnvelope = await _apiClient.getJson(
        '/signals',
        queryParameters: {'status': 'closed'},
      );
      await _database.writeEntry(cacheKey, performanceEnvelope);
      final recentClosed = unwrapList(closedEnvelope)
          .map(mapSignalSummary)
          .take(5)
          .map(mapClosedOutcome)
          .toList();
      return mapPerformanceMetrics(
        unwrapData(performanceEnvelope),
        recentClosed: recentClosed,
      );
    } catch (error) {
      if (!isNetworkFailure(error)) {
        rethrow;
      }
      final cached = await _database.readEntry(cacheKey);
      if (cached == null) {
        throw ApiException('Unable to load performance while offline.', cause: error);
      }
      return mapPerformanceMetrics(unwrapData(cached));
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
        return fixtureLegalContent;
      }
      return mapLegalContent(unwrapData(cached));
    }
  }

  String _statusParam(FeedFilterStatus status) => switch (status) {
        FeedFilterStatus.active => 'active',
        FeedFilterStatus.closed => 'closed',
        FeedFilterStatus.all => 'all',
      };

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
