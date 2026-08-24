import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/widgets/financial_disclaimer_notice.dart';
import '../../data/models/enums.dart';
import '../../data/repositories/signals_repository.dart';
import 'legal_document_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsEnabledProvider);
    final quietHours = ref.watch(quietHoursEnabledProvider);
    final quietStart = ref.watch(quietHoursStartProvider);
    final quietEnd = ref.watch(quietHoursEndProvider);
    final scenario = ref.watch(fixtureScenarioProvider);
    final dataSource = ref.watch(dataSourceModeProvider);
    final dataDeleted = ref.watch(deviceDataDeletedProvider);
    final permissionRevoked = ref.watch(pushPermissionRevokedProvider);
    final legalAsync = ref.watch(legalContentProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          if (permissionRevoked)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: MaterialBanner(
                content: const Text(
                  'System notification permission was revoked. Re-enable alerts here or in Android settings.',
                ),
                leading: const Icon(Icons.notifications_off_outlined),
                actions: [
                  TextButton(
                    onPressed: () {
                      ref.read(pushPermissionRevokedProvider.notifier).state = false;
                    },
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ),
          const _SectionTitle('Data source'),
          ...DataSourceMode.values
              .where((mode) => !kReleaseMode || mode == DataSourceMode.api)
              .map(
            (mode) => ListTile(
              title: Text(mode.label),
              subtitle: Text(
                mode == DataSourceMode.api
                    ? 'Reads server API responses with local cache fallback.'
                    : 'Uses local fixture data for UI preview and tests.',
              ),
              trailing: dataSource == mode
                  ? const Icon(Icons.check_circle, color: Colors.blue)
                  : null,
              onTap: () async {
                await ref.read(dataSourceModeProvider.notifier).setMode(mode);
                _invalidateData(ref);
              },
            ),
          ),
          const _SectionTitle('Notifications'),
          SwitchListTile(
            title: const Text('Push notifications'),
            subtitle: Text(
              notifications
                  ? 'Alerts enabled for signal updates and daily brief.'
                  : 'Requires explicit permission after onboarding.',
            ),
            value: notifications,
            onChanged: (value) => _setNotifications(context, ref, value),
          ),
          SwitchListTile(
            title: const Text('Quiet hours'),
            subtitle: Text('$quietStart – $quietEnd local time'),
            value: quietHours,
            onChanged: (value) async {
              await ref.read(quietHoursEnabledProvider.notifier).setEnabled(value);
              await _syncPreferences(ref);
            },
          ),
          if (quietHours) ...[
            ListTile(
              title: const Text('Quiet hours start'),
              trailing: DropdownButton<String>(
                value: quietStart,
                items: const [
                  DropdownMenuItem(value: '21:00', child: Text('21:00')),
                  DropdownMenuItem(value: '22:00', child: Text('22:00')),
                  DropdownMenuItem(value: '23:00', child: Text('23:00')),
                ],
                onChanged: (value) async {
                  if (value != null) {
                    await ref.read(quietHoursStartProvider.notifier).setValue(value);
                    await _syncPreferences(ref);
                  }
                },
              ),
            ),
            ListTile(
              title: const Text('Quiet hours end'),
              trailing: DropdownButton<String>(
                value: quietEnd,
                items: const [
                  DropdownMenuItem(value: '06:00', child: Text('06:00')),
                  DropdownMenuItem(value: '07:00', child: Text('07:00')),
                  DropdownMenuItem(value: '08:00', child: Text('08:00')),
                ],
                onChanged: (value) async {
                  if (value != null) {
                    await ref.read(quietHoursEndProvider.notifier).setValue(value);
                    await _syncPreferences(ref);
                  }
                },
              ),
            ),
          ],
          const _SectionTitle('Data and privacy'),
          ListTile(
            title: const Text('Watchlist storage'),
            subtitle: const Text(
              'Watchlist pairs and local price alerts are stored on this device only.',
            ),
          ),
          ListTile(
            title: const Text('Delete device data'),
            subtitle: Text(
              dataDeleted
                  ? 'Local preferences and installation registration were cleared.'
                  : 'Removes installation registration, cached API data, watchlist, and notification preferences.',
            ),
            trailing: const Icon(Icons.delete_outline),
            onTap: dataDeleted ? null : () => _confirmDeleteData(context, ref),
          ),
          const _SectionTitle('Legal & support'),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: ApiFinancialDisclaimerNotice(),
          ),
          legalAsync.when(
            loading: () => const ListTile(title: Text('Loading legal links...')),
            error: (_, __) => const ListTile(title: Text('Legal links unavailable offline')),
            data: (legal) => Column(
              children: [
                ListTile(
                  title: const Text('Risk disclosure'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _openLegal(context, 'Risk disclosure', legal.riskDisclosureUrl),
                ),
                ListTile(
                  title: const Text('Privacy policy'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _openLegal(context, 'Privacy policy', legal.privacyPolicyUrl),
                ),
                ListTile(
                  title: const Text('Methodology'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _openLegal(context, 'Methodology', legal.methodologyUrl),
                ),
                ListTile(
                  title: const Text('Contact support'),
                  subtitle: Text(legal.supportEmail),
                  trailing: const Icon(Icons.mail_outline),
                  onTap: () => _openSupport(context, legal.supportEmail, legal.supportUrl),
                ),
              ],
            ),
          ),
          if (dataSource == DataSourceMode.fixture) ...[
            const _SectionTitle('Preview fixture scenario'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Switch local fixture mode to preview loading, error, offline, stale, and empty states.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            ...FixtureScenario.values.map(
              (value) => ListTile(
                title: Text(value.label),
                trailing: scenario == value
                    ? const Icon(Icons.check_circle, color: Colors.blue)
                    : null,
                onTap: () async {
                  await ref.read(fixtureScenarioProvider.notifier).setScenario(value);
                  _invalidateData(ref);
                },
              ),
            ),
          ],
          const _SectionTitle('App'),
          ListTile(
            title: const Text('Version'),
            subtitle: Text('${AppConfig.appVersion} (Android recovery release)'),
          ),
          ListTile(
            title: const Text('Replay onboarding'),
            onTap: () async {
              await ref.read(onboardingCompletedProvider.notifier).resetForTesting();
              if (context.mounted) context.go('/onboarding');
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _setNotifications(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final coordinator = ref.read(notificationCoordinatorProvider);
    ref.read(pushPermissionRevokedProvider.notifier).state = false;

    if (enabled) {
      final result = await coordinator.enableNotifications();
      if (!result.enabled) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result.message ?? 'Notifications remain disabled.')),
          );
        }
        await ref.read(notificationsEnabledProvider.notifier).setEnabled(false);
        return;
      }
    } else {
      await coordinator.disableNotifications();
    }

    await ref.read(notificationsEnabledProvider.notifier).setEnabled(enabled);
    await _syncPreferences(ref);
  }

  Future<void> _syncPreferences(WidgetRef ref) async {
    final coordinator = ref.read(notificationCoordinatorProvider);
    await coordinator.syncPreferences(
      quietHoursEnabled: ref.read(quietHoursEnabledProvider),
      quietHoursStart: ref.read(quietHoursStartProvider),
      quietHoursEnd: ref.read(quietHoursEndProvider),
      notificationsEnabled: ref.read(notificationsEnabledProvider),
    );
  }

  Future<void> _confirmDeleteData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete device data?'),
        content: const Text(
          'This removes the installation registration, cached API data, watchlist entries, '
          'alert thresholds, and notification preferences stored on this device. '
          'Published signal history on the server is not affected.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    await ref.read(notificationCoordinatorProvider).disableNotifications();
    await ref.read(installationServiceProvider).deleteInstallation();
    await ref.read(appDatabaseProvider).clearAll();

    await ref.read(notificationsEnabledProvider.notifier).setEnabled(false);
    await ref.read(quietHoursEnabledProvider.notifier).setEnabled(false);
    ref.read(watchlistItemsStateProvider.notifier).clear();
    ref.read(deviceDataDeletedProvider.notifier).state = true;
    _invalidateData(ref);
  }

  void _invalidateData(WidgetRef ref) {
    ref.invalidate(marketDataStateProvider);
    ref.invalidate(homeDataProvider);
    ref.invalidate(performanceProvider);
    ref.invalidate(signalsFeedProvider);
    ref.invalidate(legalContentProvider);
    ref.invalidate(watchlistMarketItemsProvider);
  }

  void _openLegal(BuildContext context, String title, String url) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LegalDocumentScreen(title: title, url: url),
      ),
    );
  }

  Future<void> _openSupport(
    BuildContext context,
    String email,
    String supportUrl,
  ) async {
    final mailUri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': 'Crypto Signals - Impax24 support'},
    );
    if (await canLaunchUrl(mailUri) && await launchUrl(mailUri)) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    _openLegal(context, 'Support', supportUrl);
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
