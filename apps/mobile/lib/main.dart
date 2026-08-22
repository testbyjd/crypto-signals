import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/installation/installation_store.dart';
import 'core/notifications/push_notification_service.dart';
import 'core/providers/app_providers.dart';
import 'core/providers/repository_providers.dart';
import 'data/db/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final database = await openAppDatabase();
  final installationStore = InstallationStore(prefs: prefs);
  await installationStore.bindPreferences(prefs);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(database),
        installationStoreProvider.overrideWithValue(installationStore),
      ],
      child: const _BootstrapApp(),
    ),
  );
}

class _BootstrapApp extends ConsumerStatefulWidget {
  const _BootstrapApp();

  @override
  ConsumerState<_BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends ConsumerState<_BootstrapApp> {
  StreamSubscription<PushDeepLink>? _deepLinkSubscription;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final coordinator = ref.read(notificationCoordinatorProvider);
    await coordinator.initialize();
    _deepLinkSubscription = coordinator.deepLinks.listen((deepLink) {
      ref.read(pendingDeepLinkProvider.notifier).state = deepLink.path;
    });
    unawaited(_syncNotificationPermission());
  }

  Future<void> _syncNotificationPermission() async {
    final coordinator = ref.read(notificationCoordinatorProvider);
    final permission = await coordinator.refreshPermissionState();
    final enabled = ref.read(notificationsEnabledProvider);
    if (enabled && permission != PushPermissionState.granted) {
      ref.read(pushPermissionRevokedProvider.notifier).state = true;
      await ref.read(notificationsEnabledProvider.notifier).setEnabled(false);
    }
  }

  @override
  void dispose() {
    unawaited(_deepLinkSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const CryptoSignalsApp();
  }
}
