import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/financial_disclaimer_notice.dart';
import '../../core/widgets/signal_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeDataProvider);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: AppLayout.screenPadding,
        title: const BrandLockup(),
        actions: [
          homeAsync.maybeWhen(
            data: (home) => FreshnessBadge(
              health: home.serviceHealth,
              developmentData: home.marketData.developmentData,
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          const AppSettingsAction(),
          const SizedBox(width: 7),
        ],
      ),
      body: homeAsync.when(
        loading: () => const LoadingSkeleton(lines: 7),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(homeDataProvider),
        ),
        data: (home) {
          final activeSignals = [...home.activeSignals]
            ..sort(
              (left, right) => right.publishedAt.compareTo(left.publishedAt),
            );
          return RefreshIndicator(
            color: AppColors.brandPrimary,
            onRefresh: () async => ref.invalidate(homeDataProvider),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 30),
              children: [
                if (home.serviceHealth != ServiceHealth.healthy)
                  ServiceStatusBanner(
                    health: home.serviceHealth,
                    message: home.serviceMessage,
                  ),
                if (activeSignals.isNotEmpty) ...[
                  SectionHeader(
                    title: 'Latest active signal',
                    action: TextButton(
                      onPressed: () => context.go('/signals'),
                      child: const Text('View all'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: SignalCard(
                      key: const Key('home-latest-signal'),
                      signal: activeSignals.first,
                      compact: true,
                      onTap: () =>
                          context.go('/signals/${activeSignals.first.slug}'),
                    ),
                  ),
                  if (activeSignals.length > 1) ...[
                    const SectionHeader(title: 'More active signals'),
                    ...activeSignals
                        .skip(1)
                        .take(2)
                        .map(
                          (signal) => Padding(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                            child: SignalCard(
                              signal: signal,
                              compact: true,
                              onTap: () =>
                                  context.go('/signals/${signal.slug}'),
                            ),
                          ),
                        ),
                  ],
                ] else ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: EmptyStateView(
                      title: 'No active setups right now',
                      message:
                          'Market updates and the transparent record remain available while new setups are prepared.',
                      icon: Icons.radar_rounded,
                    ),
                  ),
                ],
                const SectionHeader(title: 'Market pulse'),
                _CompactMarketStrip(home: home),
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 14, 18, 0),
                  child: ApiCompactFinancialDisclaimerNotice(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                  child: _MoreMarketInsights(home: home),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CompactMarketStrip extends StatelessWidget {
  const _CompactMarketStrip({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final moodColor = switch (home.marketState) {
      MarketState.bullish => AppColors.positive,
      MarketState.riskOff => AppColors.negative,
      MarketState.volatile => AppColors.caution,
      MarketState.neutral => AppColors.textSecondary,
    };
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: home.tickers.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _MarketStripTile(
              semanticLabel:
                  'Market state ${home.marketState.label}, updated ${formatRelativeAge(home.marketUpdatedAt)}',
              icon: Icons.radar_rounded,
              title: 'MARKET STATE',
              value: home.marketState.label,
              detail: formatRelativeAge(home.marketUpdatedAt),
              color: moodColor,
            );
          }
          final ticker = home.tickers[index - 1];
          final movement =
              double.tryParse(ticker.changePercent24h.replaceFirst('+', '')) ??
              0;
          final color = movement > 0
              ? AppColors.positive
              : movement < 0
              ? AppColors.negative
              : AppColors.textSecondary;
          final base = ticker.symbol.replaceAll('USDT', '');
          return _MarketStripTile(
            semanticLabel:
                '$base price ${ticker.price}, 24 hour change ${ticker.changePercent24h} percent',
            iconWidget: CoinAvatar(symbol: ticker.symbol, size: 28),
            title: '$base / USDT',
            value: ticker.price,
            detail: '${ticker.changePercent24h}% 24H',
            color: color,
          );
        },
      ),
    );
  }
}

class _MarketStripTile extends StatelessWidget {
  const _MarketStripTile({
    required this.semanticLabel,
    required this.title,
    required this.value,
    required this.detail,
    required this.color,
    this.icon,
    this.iconWidget,
  });

  final String semanticLabel;
  final String title;
  final String value;
  final String detail;
  final Color color;
  final IconData? icon;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        width: 158,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            iconWidget ?? Icon(icon, color: color, size: 25),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreMarketInsights extends StatelessWidget {
  const _MoreMarketInsights({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ExpansionTile(
        key: const Key('more-market-insights'),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: const Icon(
          Icons.insights_outlined,
          color: AppColors.brandTealBright,
        ),
        title: const Text('More market insights'),
        subtitle: const Text('Brief, movers, outcomes and today’s record'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
            child: _TodayPerformance(home: home),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: AppCard(
              semanticLabel:
                  'Daily brief, ${home.dailyBrief.title}, ${home.dailyBrief.summary}, '
                  'published ${formatRelativeAge(home.dailyBrief.publishedAt)}',
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAILY BRIEF',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    home.dailyBrief.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(home.dailyBrief.summary),
                ],
              ),
            ),
          ),
          if (home.watchlistMovers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Column(
                children: home.watchlistMovers
                    .take(3)
                    .map(
                      (ticker) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TickerChip(ticker: ticker, wide: true),
                      ),
                    )
                    .toList(),
              ),
            ),
          if (home.recentOutcomes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Column(
                children: home.recentOutcomes
                    .take(3)
                    .map(
                      (outcome) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutcomeChip(outcome: outcome),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _TodayPerformance extends StatelessWidget {
  const _TodayPerformance({required this.home});
  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final reference = home.marketUpdatedAt.toLocal();
    final today = home.recentOutcomes.where((outcome) {
      final closed = outcome.closedAt.toLocal();
      return closed.year == reference.year &&
          closed.month == reference.month &&
          closed.day == reference.day;
    });
    final wins = today
        .where((item) => item.outcome == SignalOutcome.win)
        .length;
    final losses = today
        .where((item) => item.outcome == SignalOutcome.loss)
        .length;
    return AppCard(
      semanticLabel:
          "Today's performance, $wins wins, $losses losses, ${home.activeSignals.length} active signals",
      child: Row(
        children: [
          _TodayMetric(
            label: 'WINS',
            value: wins,
            color: AppColors.positive,
            icon: Icons.arrow_upward,
          ),
          _TodayMetric(
            label: 'LOSSES',
            value: losses,
            color: AppColors.negative,
            icon: Icons.arrow_downward,
          ),
          _TodayMetric(
            label: 'ACTIVE',
            value: home.activeSignals.length,
            color: AppColors.brandTealBright,
            icon: Icons.radar_rounded,
          ),
        ],
      ),
    );
  }
}

class _TodayMetric extends StatelessWidget {
  const _TodayMetric({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$value ${label.toLowerCase()}',
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 5),
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
