import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/financial_disclaimer_notice.dart';
import '../../core/widgets/setup_chart.dart';
import '../../core/widgets/signal_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeDataProvider);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    // The card's content scales with the text, so a flat +24px allowance was
    // far short at large accessibility sizes and the strip clipped its cards.
    final tickerStripHeight = 164.0 * textScale.clamp(1.0, 2.0);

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
          IconButton(
            onPressed: () => context.go('/settings'),
            tooltip: 'Notification settings',
            icon: const Badge(
              smallSize: 7,
              backgroundColor: AppColors.brandMagenta,
              child: Icon(Icons.notifications_none_rounded),
            ),
          ),
          const SizedBox(width: 7),
        ],
      ),
      body: homeAsync.when(
        loading: () => const LoadingSkeleton(lines: 7),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(homeDataProvider),
        ),
        data: (home) => RefreshIndicator(
          color: AppColors.brandPrimary,
          onRefresh: () async => ref.invalidate(homeDataProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 30),
            children: [
              if (home.serviceHealth != ServiceHealth.healthy)
                ServiceStatusBanner(health: home.serviceHealth, message: home.serviceMessage),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 17, 18, 0),
                child: _MarketPulseHeader(home: home),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: tickerStripHeight,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: home.tickers.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 11),
                  itemBuilder: (context, index) => SizedBox(
                    width: 168,
                    child: TickerChip(ticker: home.tickers[index]),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: ApiFinancialDisclaimerNotice(),
              ),
              if (home.activeSignals.isNotEmpty) ...[
                SectionHeader(
                  title: 'Featured live setup',
                  action: TextButton(
                    onPressed: () => context.go('/signals'),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('View all'),
                        SizedBox(width: 5),
                        Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: _FeaturedSetup(
                    signal: home.activeSignals.first,
                    currentPrice: _priceFor(home.tickers, home.activeSignals.first),
                    onTap: () => context.go('/signals/${home.activeSignals.first.slug}'),
                  ),
                ),
              ],
              const SectionHeader(title: 'Active signals'),
              if (home.activeSignals.isEmpty)
                const EmptyStateView(
                  title: 'No active setups right now',
                  message:
                      'Market pulse, daily brief, and recent outcomes remain available while new setups are prepared.',
                  icon: Icons.radar_rounded,
                )
              else
                ...home.activeSignals.skip(1).take(3).map(
                      (signal) => Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 11),
                        child: SignalCard(
                          signal: signal,
                          compact: true,
                          onTap: () => context.go('/signals/${signal.slug}'),
                        ),
                      ),
                    ),
              const SectionHeader(title: "Today's performance"),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: _TodayPerformance(home: home),
              ),
              const SectionHeader(title: 'Daily brief'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: AppCard(
                  semanticLabel:
                      'Daily brief, ${home.dailyBrief.title}, ${home.dailyBrief.summary}, '
                      'published ${formatRelativeAge(home.dailyBrief.publishedAt)}',
                  gradient: AppGradients.surfaceGlow,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.brandMagenta.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.auto_awesome, color: AppColors.brandMagentaBright, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(home.dailyBrief.title, style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 7),
                            Text(home.dailyBrief.summary),
                            const SizedBox(height: 9),
                            Text(
                              'PUBLISHED ${formatRelativeAge(home.dailyBrief.publishedAt).toUpperCase()}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.75,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SectionHeader(title: 'Trending / watchlist movers'),
              ...home.watchlistMovers.take(3).map(
                    (ticker) => Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                      child: TickerChip(ticker: ticker, wide: true),
                    ),
                  ),
              if (home.recentOutcomes.isNotEmpty) ...[
                const SectionHeader(title: 'Recent outcomes'),
                ...home.recentOutcomes.take(3).map(
                      (outcome) => Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                        child: OutcomeChip(outcome: outcome),
                      ),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _priceFor(List<Ticker> tickers, SignalSummary signal) {
    for (final ticker in tickers) {
      if (ticker.symbol == signal.instrument.symbol) return ticker.price;
    }
    return signal.entryMin;
  }
}

class _MarketPulseHeader extends StatelessWidget {
  const _MarketPulseHeader({required this.home});
  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final moodColor = switch (home.marketState) {
      MarketState.bullish => AppColors.positive,
      MarketState.riskOff => AppColors.negative,
      MarketState.volatile => AppColors.caution,
      MarketState.neutral => AppColors.textSecondary,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MARKET PULSE', style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 5),
              Text(
                'Updated ${formatRelativeAge(home.marketUpdatedAt)} · BTC, ETH and tracked movers',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: moodColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: moodColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Market state', style: TextStyle(color: AppColors.textMuted, fontSize: 9)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(Icons.circle, size: 7, color: moodColor),
                  const SizedBox(width: 5),
                  Text(
                    home.marketState.label.toUpperCase(),
                    style: TextStyle(color: moodColor, fontSize: 10, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeaturedSetup extends StatelessWidget {
  const _FeaturedSetup({required this.signal, required this.currentPrice, required this.onTap});
  final SignalSummary signal;
  final String currentPrice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final target = SignalTarget(sequence: 1, price: signal.nearestTarget);
    final rr = setupRiskReward(signal, [target]);
    return AppCard(
      semanticLabel:
          'Featured setup, ${signal.instrument.pairLabel}, ${signal.direction.label}, '
          'entry ${signal.entryZoneLabel}, target ${signal.nearestTarget}, stop ${signal.stopLoss}',
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      borderColor: AppColors.brandPrimary.withValues(alpha: 0.38),
      gradient: AppGradients.surfaceGlow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CoinAvatar(symbol: signal.instrument.symbol, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(signal.instrument.pairLabel, style: Theme.of(context).textTheme.titleLarge),
                    Text(
                      '${signal.instrument.exchange} · ${signal.instrument.marketType?.label ?? 'Unclassified'} · ${signal.timeframe}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: signal.direction.label,
                icon: signal.direction == SignalDirection.long
                    ? Icons.north_east_rounded
                    : Icons.south_east_rounded,
                tone: signal.direction == SignalDirection.long
                    ? BadgeTone.brand
                    : BadgeTone.magenta,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SetupChart(
            signal: signal,
            targets: [target],
            currentPrice: currentPrice,
            height: 188,
            compact: true,
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(child: LabelValue(label: 'Risk / reward', value: '1 : ${rr.toStringAsFixed(2)}')),
              Expanded(
                child: LabelValue(
                  label: 'Target TP1',
                  value: signal.nearestTarget,
                  valueColor: AppColors.positive,
                ),
              ),
              Expanded(
                child: LabelValue(
                  label: 'Stop loss',
                  value: signal.stopLoss,
                  valueColor: AppColors.negative,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SetupProgress(signal: signal),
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
    final wins = today.where((item) => item.outcome == SignalOutcome.win).length;
    final losses = today.where((item) => item.outcome == SignalOutcome.loss).length;
    return AppCard(
      semanticLabel:
          "Today's performance, $wins wins, $losses losses, ${home.activeSignals.length} active signals",
      child: Row(
        children: [
          _TodayMetric(label: 'WINS', value: wins, color: AppColors.positive, icon: Icons.arrow_upward),
          _TodayMetric(label: 'LOSSES', value: losses, color: AppColors.negative, icon: Icons.arrow_downward),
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
  const _TodayMetric({required this.label, required this.value, required this.color, required this.icon});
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
            Text('$value', style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900)),
            Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
