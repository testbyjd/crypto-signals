import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers/app_providers.dart';
import '../core/providers/repository_providers.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common_widgets.dart';
import '../core/widgets/financial_disclaimer_notice.dart';
import '../data/fixtures/fixture_data.dart';
import '../data/models/enums.dart';
import '../data/repositories/signals_repository.dart';
import 'router.dart';

class CryptoSignalsApp extends ConsumerWidget {
  const CryptoSignalsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final marketDataAsync = ref.watch(marketDataStateProvider);
    final fixtureActive = ref.watch(dataSourceModeProvider) ==
            DataSourceMode.fixture ||
        ref.watch(fixtureScenarioProvider) != FixtureScenario.normal;
    final marketData = marketDataAsync.asData?.value ??
        (fixtureActive ? fixtureMarketDataState : null);

    return MaterialApp.router(
      title: 'Crypto Signals - Impax24',
      theme: AppTheme.dark(),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      // Android can request up to 2x text. The dense market layouts hold
      // together to about 1.6x; beyond that cards and bars start clipping, and
      // clipped numbers are worse for the user than slightly smaller ones.
      builder: (context, child) {
        final app = child ?? const SizedBox.shrink();
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: marketData?.developmentData == true
              ? Column(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: DevelopmentDataIndicator(state: marketData!),
                    ),
                    Expanded(child: app),
                  ],
                )
              : app,
        );
      },
    );
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    _OnboardingPageData(
      title: 'Timestamped setups. Complete outcome history.',
      body:
          'Every published setup is recorded before the outcome is known. '
          'Wins, losses, expiries, and cancellations stay visible.',
      icon: Icons.history_edu_outlined,
    ),
    _OnboardingPageData(
      title: 'Entry, targets, stop, expiry, and risk shown before the result.',
      body:
          'Review the full trade plan up front — entry zone, targets, stop loss, '
          'timeframe, expiry, and risk label — before acting on a setup.',
      icon: Icons.rule_outlined,
    ),
    _OnboardingPageData(
      title: 'Crypto markets are high risk. Signals are informational and never guaranteed.',
      body:
          'This app does not execute trades or connect to your exchange. '
          'Alerts and setups are for information only; you remain responsible for every decision.',
      icon: Icons.warning_amber_outlined,
    ),
  ];

  Future<void> _finish() async {
    await ref.read(onboardingCompletedProvider.notifier).complete();
    if (mounted) context.go('/home');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _finish,
                    child: const Text('Skip'),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (index) => setState(() => _page = index),
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      return LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight - 48,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(page.icon, size: 72, color: AppColors.brandPrimary),
                                const SizedBox(height: 24),
                                Text(
                                  page.title,
                                  style: Theme.of(context).textTheme.headlineSmall,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  page.body,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                  textAlign: TextAlign.center,
                                ),
                                if (index == _pages.length - 1) ...[
                                  const SizedBox(height: 18),
                                  const ApiFinancialDisclaimerNotice(),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages.length, (index) {
                    final selected = index == _page;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: selected ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.brandPrimary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: SizedBox(
                    width: double.infinity,
                    height: AppLayout.minTapTarget,
                    child: FilledButton(
                      onPressed: () {
                        if (_page < _pages.length - 1) {
                          _controller.nextPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                          );
                        } else {
                          _finish();
                        }
                      },
                      child: Text(_page < _pages.length - 1 ? 'Continue' : 'Get started'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.title,
    required this.body,
    required this.icon,
  });

  final String title;
  final String body;
  final IconData icon;
}
