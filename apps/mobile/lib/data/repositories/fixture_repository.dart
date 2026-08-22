import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../data/fixtures/fixture_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

class FixtureRepository {
  const FixtureRepository();

  Future<HomeData> fetchHome(FixtureScenario scenario) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load home data in fixture mode.');
    }
    return buildFixtureHome(scenario: scenario);
  }

  Future<List<SignalSummary>> fetchSignals({
    required FixtureScenario scenario,
    FeedFilterStatus status = FeedFilterStatus.active,
    MarketType? marketType,
    SignalDirection? direction,
    RiskLevel? risk,
    String search = '',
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

  Future<SignalDetail?> fetchSignalDetail(
    String slug,
    FixtureScenario scenario,
  ) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load signal detail.');
    }
    return fixtureSignalDetails[slug];
  }

  Future<PerformanceMetrics> fetchPerformance(
    FixtureScenario scenario, {
    String range = '30d',
  }) async {
    await _simulateLatency(scenario);
    if (scenario == FixtureScenario.error) {
      throw Exception('Unable to load performance metrics.');
    }
    return buildFixturePerformance(range: range);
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

final homeDataProvider = FutureProvider<HomeData>((ref) async {
  final scenario = ref.watch(fixtureScenarioProvider);
  return ref.read(fixtureRepositoryProvider).fetchHome(scenario);
});

final performanceProvider = FutureProvider.family<PerformanceMetrics, String>(
  (ref, range) async {
    final scenario = ref.watch(fixtureScenarioProvider);
    return ref.read(fixtureRepositoryProvider).fetchPerformance(scenario, range: range);
  },
);

final signalDetailProvider = Provider.family<SignalDetail?, String>((ref, slug) {
  ref.watch(fixtureScenarioProvider);
  if (ref.read(fixtureScenarioProvider) == FixtureScenario.error) {
    throw Exception('Unable to load signal detail.');
  }
  return fixtureSignalDetails[slug];
});

final legalContentProvider = Provider<LegalContent>((ref) => fixtureLegalContent);
