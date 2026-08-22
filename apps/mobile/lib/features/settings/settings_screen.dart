import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../data/models/enums.dart';
import '../../data/repositories/fixture_repository.dart';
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
    final dataDeleted = ref.watch(deviceDataDeletedProvider);
    final legal = ref.watch(legalContentProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionTitle('Notifications'),
          SwitchListTile(
            title: const Text('Push notifications'),
            subtitle: const Text('Requires explicit permission after onboarding.'),
            value: notifications,
            onChanged: (value) =>
                ref.read(notificationsEnabledProvider.notifier).state = value,
          ),
          SwitchListTile(
            title: const Text('Quiet hours'),
            subtitle: Text('$quietStart – $quietEnd local time'),
            value: quietHours,
            onChanged: (value) =>
                ref.read(quietHoursEnabledProvider.notifier).state = value,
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
                onChanged: (value) {
                  if (value != null) {
                    ref.read(quietHoursStartProvider.notifier).state = value;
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
                onChanged: (value) {
                  if (value != null) {
                    ref.read(quietHoursEndProvider.notifier).state = value;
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
                  ? 'Local preferences cleared in this fixture session.'
                  : 'Removes installation preferences and local watchlist data.',
            ),
            trailing: const Icon(Icons.delete_outline),
            onTap: dataDeleted
                ? null
                : () => _confirmDeleteData(context, ref),
          ),
          const _SectionTitle('Legal & support'),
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
            subtitle: Text(legal.supportEmailPlaceholder),
            trailing: const Icon(Icons.mail_outline),
          ),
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
                ref.invalidate(homeDataProvider);
                ref.invalidate(performanceProvider);
                ref.invalidate(signalDetailProvider);
              },
            ),
          ),
          const _SectionTitle('App'),
          ListTile(
            title: const Text('Version'),
            subtitle: const Text('1.0.0 (Stage 1 fixtures)'),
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

  Future<void> _confirmDeleteData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete device data?'),
        content: const Text(
          'This removes local watchlist entries, alert thresholds, and notification preferences '
          'stored on this device. Published signal history on the server is not affected.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(notificationsEnabledProvider.notifier).state = false;
      ref.read(quietHoursEnabledProvider.notifier).state = false;
      ref.read(watchlistItemsStateProvider.notifier).clear();
      ref.read(deviceDataDeletedProvider.notifier).state = true;
    }
  }

  void _openLegal(BuildContext context, String title, String url) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LegalDocumentScreen(title: title, url: url),
      ),
    );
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
