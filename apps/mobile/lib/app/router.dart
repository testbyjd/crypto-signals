import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import 'app.dart';
import '../features/home/home_screen.dart';
import '../features/performance/performance_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/signals/signal_detail_screen.dart';
import '../features/signals/signals_screen.dart';
import '../features/watchlist/watchlist_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const tabs = [
    _NavTab(label: 'Home', icon: Icons.home_outlined, selectedIcon: Icons.home),
    _NavTab(label: 'Signals', icon: Icons.list_alt_outlined, selectedIcon: Icons.list_alt),
    _NavTab(label: 'Performance', icon: Icons.insights_outlined, selectedIcon: Icons.insights),
    _NavTab(label: 'Watchlist', icon: Icons.star_outline, selectedIcon: Icons.star),
    _NavTab(label: 'Settings', icon: Icons.settings_outlined, selectedIcon: Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CenteredShell(child: navigationShell),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: navigationShell.goBranch,
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}

class CenteredShell extends StatelessWidget {
  const CenteredShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
        child: child,
      ),
    );
  }
}

class _NavTab {
  const _NavTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(this._ref) {
    _ref.listen(onboardingCompletedProvider, (_, __) => notifyListeners());
    _ref.listen(fixtureScenarioProvider, (_, __) => notifyListeners());
    _ref.listen(dataSourceModeProvider, (_, __) => notifyListeners());
    _ref.listen(pendingDeepLinkProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;
}

final _routerRefreshProvider = Provider<_RouterRefresh>((ref) {
  final notifier = _RouterRefresh(ref);
  ref.onDispose(notifier.dispose);
  return notifier;
});

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingCompleted = ref.watch(onboardingCompletedProvider);
  final pendingDeepLink = ref.watch(pendingDeepLinkProvider);
  final refresh = ref.watch(_routerRefreshProvider);

  final router = GoRouter(
    refreshListenable: refresh,
    initialLocation: pendingDeepLink ?? '/home',
    redirect: (context, state) {
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!onboardingCompleted && !onOnboarding) return '/onboarding';
      if (onboardingCompleted && onOnboarding) return '/home';

      final pending = ref.read(pendingDeepLinkProvider);
      if (pending != null && state.matchedLocation != pending) {
        ref.read(pendingDeepLinkProvider.notifier).state = null;
        return pending;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/signals',
                builder: (context, state) => const SignalsScreen(),
                routes: [
                  GoRoute(
                    path: ':slug',
                    builder: (context, state) => SignalDetailScreen(
                      slug: state.pathParameters['slug']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/performance',
                builder: (context, state) => const PerformanceScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/watchlist',
                builder: (context, state) => const WatchlistScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  return router;
});
