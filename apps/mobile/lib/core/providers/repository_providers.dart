import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/installation/installation_service.dart';
import '../../core/installation/installation_store.dart';
import '../../core/networking/api_client.dart';
import '../../core/notifications/notification_coordinator.dart';
import '../../data/db/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';
import '../../data/repositories/api_signals_repository.dart';
import '../../data/repositories/delegating_signals_repository.dart';
import '../../data/repositories/fixture_repository.dart';
import '../../data/repositories/signals_repository.dart';
import '../../features/signals/signals_screen.dart';
import '../providers/app_providers.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('AppDatabase must be overridden at startup.');
});

final installationStoreProvider = Provider<InstallationStore>((ref) {
  throw UnimplementedError('InstallationStore must be overridden at startup.');
});

final installationServiceProvider = Provider<InstallationService>((ref) {
  return InstallationService(
    apiClient: ref.watch(apiClientProvider),
    store: ref.watch(installationStoreProvider),
  );
});

final notificationCoordinatorProvider = Provider<NotificationCoordinator>((
  ref,
) {
  return NotificationCoordinator(
    installationService: ref.watch(installationServiceProvider),
  );
});

final dataSourceModeProvider =
    StateNotifierProvider<DataSourceModeNotifier, DataSourceMode>((ref) {
      final prefs = ref.watch(sharedPreferencesProvider);
      return DataSourceModeNotifier(prefs);
    });

class DataSourceModeNotifier extends StateNotifier<DataSourceMode> {
  DataSourceModeNotifier(this._prefs) : super(_loadMode(_prefs));

  final SharedPreferences _prefs;
  static const _key = 'data_source_mode';

  static DataSourceMode _loadMode(SharedPreferences prefs) {
    if (kReleaseMode) return DataSourceMode.api;
    final raw = prefs.getString(_key);
    if (raw == null) {
      return DataSourceMode.api;
    }
    return DataSourceMode.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => DataSourceMode.api,
    );
  }

  Future<void> setMode(DataSourceMode mode) async {
    if (kReleaseMode && mode == DataSourceMode.fixture) {
      throw StateError(
        'Local fixture providers cannot run in production builds.',
      );
    }
    await _prefs.setString(_key, mode.name);
    state = mode;
  }
}

final apiSignalsRepositoryProvider = Provider<ApiSignalsRepository>((ref) {
  return ApiSignalsRepository(
    apiClient: ref.watch(apiClientProvider),
    database: ref.watch(appDatabaseProvider),
  );
});

final signalsRepositoryProvider = Provider<SignalsRepository>((ref) {
  return DelegatingSignalsRepository(
    fixtureRepository: ref.watch(fixtureRepositoryProvider),
    apiRepository: ref.watch(apiSignalsRepositoryProvider),
    useFixtures: () {
      if (kReleaseMode) return false;
      final mode = ref.read(dataSourceModeProvider);
      if (mode == DataSourceMode.fixture) {
        return true;
      }
      return ref.read(fixtureScenarioProvider) != FixtureScenario.normal;
    },
  );
});

final homeDataProvider = FutureProvider<HomeData>((ref) async {
  final scenario = ref.watch(fixtureScenarioProvider);
  if (scenario == FixtureScenario.loading) {
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }
  return ref.read(signalsRepositoryProvider).fetchHome(scenario: scenario);
});

final marketDataStateProvider = FutureProvider<MarketDataState>((ref) async {
  final scenario = ref.watch(fixtureScenarioProvider);
  ref.watch(dataSourceModeProvider);
  return ref
      .read(signalsRepositoryProvider)
      .fetchMarketDataState(scenario: scenario);
});

final performanceProvider = FutureProvider.family<PerformanceMetrics, String>((
  ref,
  range,
) async {
  final scenario = ref.watch(fixtureScenarioProvider);
  if (scenario == FixtureScenario.loading) {
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }
  return ref
      .read(signalsRepositoryProvider)
      .fetchPerformance(range: range, scenario: scenario);
});

final watchlistMarketItemsProvider = FutureProvider<List<WatchlistItem>>((
  ref,
) async {
  final scenario = ref.watch(fixtureScenarioProvider);
  final localItems = ref.watch(watchlistItemsStateProvider);
  if (localItems.isEmpty) return const [];
  final tickers = await ref
      .read(signalsRepositoryProvider)
      .fetchTickers(
        localItems.map((item) => item.symbol).toList(growable: false),
        scenario: scenario,
      );
  final bySymbol = {for (final ticker in tickers) ticker.symbol: ticker};
  return [
    for (final item in localItems) item.copyWith(ticker: bySymbol[item.symbol]),
  ];
});

final supportedInstrumentsProvider = FutureProvider<List<Instrument>>((ref) {
  final scenario = ref.watch(fixtureScenarioProvider);
  ref.watch(dataSourceModeProvider);
  return ref
      .read(signalsRepositoryProvider)
      .fetchSupportedInstruments(scenario: scenario);
});

final signalDetailProvider = FutureProvider.family<SignalDetail?, String>((
  ref,
  slug,
) async {
  final scenario = ref.watch(fixtureScenarioProvider);
  if (scenario == FixtureScenario.loading) {
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }
  if (scenario == FixtureScenario.error) {
    throw Exception('Unable to load signal detail.');
  }
  return ref
      .read(signalsRepositoryProvider)
      .fetchSignalDetail(slug, scenario: scenario);
});

final signalCandlesProvider = FutureProvider.family<SignalCandleSeries, String>(
  (ref, slug) async {
    final scenario = ref.watch(fixtureScenarioProvider);
    return ref
        .read(signalsRepositoryProvider)
        .fetchSignalCandles(slug, scenario: scenario);
  },
);

final legalContentProvider = FutureProvider<LegalContent>((ref) {
  return ref.watch(signalsRepositoryProvider).fetchLegalContent();
});

final signalsFeedProvider =
    FutureProvider.family<List<SignalSummary>, SignalFeedFilters>((
      ref,
      filters,
    ) async {
      final scenario = ref.watch(fixtureScenarioProvider);
      if (scenario == FixtureScenario.loading) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (scenario == FixtureScenario.error) {
        throw Exception('Unable to load signals.');
      }
      return ref
          .read(signalsRepositoryProvider)
          .fetchSignals(
            status: filters.status,
            marketType: filters.marketType,
            direction: filters.direction,
            risk: filters.risk,
            search: filters.search,
            scenario: scenario,
          );
    });

final pendingDeepLinkProvider = StateProvider<String?>((ref) => null);
