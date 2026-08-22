import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/signal_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/repositories/fixture_repository.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crypto Signals'),
        actions: [
          Semantics(
            label: 'Service status indicator',
            child: homeAsync.maybeWhen(
              data: (home) => Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Chip(
                  avatar: Icon(
                    home.serviceHealth == ServiceHealth.healthy
                        ? Icons.circle
                        : Icons.warning_amber_rounded,
                    size: 14,
                    color: home.serviceHealth == ServiceHealth.healthy
                        ? Colors.green
                        : Colors.amber,
                  ),
                  label: Text(home.serviceHealth.label),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ),
        ],
      ),
      body: homeAsync.when(
        loading: () => const LoadingSkeleton(lines: 6),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(homeDataProvider),
        ),
        data: (home) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(homeDataProvider),
          child: ListView(
            children: [
              if (home.serviceHealth != ServiceHealth.healthy)
                ServiceStatusBanner(
                  health: home.serviceHealth,
                  message: home.serviceMessage,
                ),
              SectionHeader(title: 'Market state'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        home.marketState.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(home.marketState.summary),
                      const SizedBox(height: 8),
                      Text(
                        'Updated ${formatLocalTimestamp(home.marketUpdatedAt)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              SectionHeader(title: 'BTC / ETH'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final ticker in home.tickers) ...[
                      Expanded(child: TickerChip(ticker: ticker)),
                      if (ticker != home.tickers.last) const SizedBox(width: 12),
                    ],
                  ],
                ),
              ),
              SectionHeader(
                title: 'Active signals',
                action: TextButton(
                  onPressed: () => context.go('/signals'),
                  child: const Text('View all'),
                ),
              ),
              if (home.activeSignals.isEmpty)
                const EmptyStateView(
                  title: 'No active setups right now',
                  message:
                      'Market pulse, daily brief, and recent outcomes remain available while new setups are prepared.',
                  icon: Icons.notifications_active_outlined,
                )
              else
                ...home.activeSignals.map(
                  (signal) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: SignalCard(
                      signal: signal,
                      onTap: () => context.go('/signals/${signal.slug}'),
                    ),
                  ),
                ),
              SectionHeader(title: 'Daily brief'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        home.dailyBrief.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(home.dailyBrief.summary),
                      const SizedBox(height: 8),
                      Text(
                        'Published ${formatRelativeAge(home.dailyBrief.publishedAt)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              SectionHeader(title: 'Recent outcomes'),
              ...home.recentOutcomes.map(
                (outcome) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: OutcomeChip(outcome: outcome),
                ),
              ),
              SectionHeader(title: 'Watchlist movers'),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  children: home.watchlistMovers
                      .map((ticker) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TickerChip(ticker: ticker),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
