import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/fixtures/fixture_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

const _onboardingKey = 'onboarding_completed';
const _fixtureScenarioKey = 'fixture_scenario';
const _notificationsEnabledKey = 'notifications_enabled';
const _quietHoursEnabledKey = 'quiet_hours_enabled';
const _quietHoursStartKey = 'quiet_hours_start';
const _quietHoursEndKey = 'quiet_hours_end';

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
    if (kReleaseMode) return FixtureScenario.normal;
    final raw = prefs.getString(_fixtureScenarioKey);
    if (raw == null) return FixtureScenario.normal;
    return FixtureScenario.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => FixtureScenario.normal,
    );
  }

  Future<void> setScenario(FixtureScenario scenario) async {
    if (kReleaseMode && scenario != FixtureScenario.normal) {
      throw StateError('Fixture scenarios cannot run in production builds.');
    }
    await _prefs.setString(_fixtureScenarioKey, scenario.name);
    state = scenario;
  }
}

final notificationsEnabledProvider =
    StateNotifierProvider<NotificationsEnabledNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return NotificationsEnabledNotifier(prefs);
});

class NotificationsEnabledNotifier extends StateNotifier<bool> {
  NotificationsEnabledNotifier(this._prefs)
      : super(_prefs.getBool(_notificationsEnabledKey) ?? false);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool value) async {
    await _prefs.setBool(_notificationsEnabledKey, value);
    state = value;
  }
}

final quietHoursEnabledProvider =
    StateNotifierProvider<QuietHoursEnabledNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return QuietHoursEnabledNotifier(prefs);
});

class QuietHoursEnabledNotifier extends StateNotifier<bool> {
  QuietHoursEnabledNotifier(this._prefs)
      : super(_prefs.getBool(_quietHoursEnabledKey) ?? false);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool value) async {
    await _prefs.setBool(_quietHoursEnabledKey, value);
    state = value;
  }
}

final quietHoursStartProvider =
    StateNotifierProvider<QuietHoursValueNotifier, String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return QuietHoursValueNotifier(prefs, _quietHoursStartKey, '22:00');
});

final quietHoursEndProvider =
    StateNotifierProvider<QuietHoursValueNotifier, String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return QuietHoursValueNotifier(prefs, _quietHoursEndKey, '07:00');
});

class QuietHoursValueNotifier extends StateNotifier<String> {
  QuietHoursValueNotifier(this._prefs, this._key, String defaultValue)
      : super(_prefs.getString(_key) ?? defaultValue);

  final SharedPreferences _prefs;
  final String _key;

  Future<void> setValue(String value) async {
    await _prefs.setString(_key, value);
    state = value;
  }
}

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

final pushPermissionRevokedProvider = StateProvider<bool>((ref) => false);
