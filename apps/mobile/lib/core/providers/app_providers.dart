import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/fixtures/fixture_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

const _onboardingKey = 'onboarding_completed';
const _fixtureScenarioKey = 'fixture_scenario';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden at startup.');
});

final onboardingCompletedProvider =
    StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return OnboardingNotifier(prefs);
});

class OnboardingNotifier extends StateNotifier<bool> {
  OnboardingNotifier(this._prefs) : super(_prefs.getBool(_onboardingKey) ?? false);

  final SharedPreferences _prefs;

  Future<void> complete() async {
    await _prefs.setBool(_onboardingKey, true);
    state = true;
  }

  Future<void> resetForTesting() async {
    await _prefs.remove(_onboardingKey);
    state = false;
  }
}

final fixtureScenarioProvider =
    StateNotifierProvider<FixtureScenarioNotifier, FixtureScenario>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return FixtureScenarioNotifier(prefs);
});

class FixtureScenarioNotifier extends StateNotifier<FixtureScenario> {
  FixtureScenarioNotifier(this._prefs) : super(_loadScenario(_prefs));

  final SharedPreferences _prefs;

  static FixtureScenario _loadScenario(SharedPreferences prefs) {
    final raw = prefs.getString(_fixtureScenarioKey);
    if (raw == null) return FixtureScenario.normal;
    return FixtureScenario.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => FixtureScenario.normal,
    );
  }

  Future<void> setScenario(FixtureScenario scenario) async {
    await _prefs.setString(_fixtureScenarioKey, scenario.name);
    state = scenario;
  }
}

final notificationsEnabledProvider = StateProvider<bool>((ref) => false);
final quietHoursEnabledProvider = StateProvider<bool>((ref) => false);
final quietHoursStartProvider = StateProvider<String>((ref) => '22:00');
final quietHoursEndProvider = StateProvider<String>((ref) => '07:00');

final watchlistItemsStateProvider =
    StateNotifierProvider<WatchlistItemsNotifier, List<WatchlistItem>>((ref) {
  return WatchlistItemsNotifier(List<WatchlistItem>.from(fixtureWatchlist));
});

class WatchlistItemsNotifier extends StateNotifier<List<WatchlistItem>> {
  WatchlistItemsNotifier(super.initial);

  void addInstrument(Instrument instrument) {
    if (state.any((item) => item.symbol == instrument.symbol)) return;
    state = [
      ...state,
      WatchlistItem(
        symbol: instrument.symbol,
        pairLabel: instrument.pairLabel,
        price: '0.00',
        changePercent24h: '0.00',
        updatedAt: DateTime.now().toUtc(),
      ),
    ];
  }

  void remove(String symbol) {
    state = state.where((item) => item.symbol != symbol).toList();
  }

  void updateAlert(
    String symbol, {
    bool? alertEnabled,
    String? alertPrice,
  }) {
    state = [
      for (final item in state)
        if (item.symbol == symbol)
          item.copyWith(
            alertEnabled: alertEnabled ?? item.alertEnabled,
            alertPrice: alertPrice ?? item.alertPrice,
          )
        else
          item,
    ];
  }

  void clear() {
    state = [];
  }
}

final watchlistItemsProvider = Provider<List<WatchlistItem>>((ref) {
  ref.watch(fixtureScenarioProvider);
  return ref.watch(watchlistItemsStateProvider);
});

final deviceDataDeletedProvider = StateProvider<bool>((ref) => false);
