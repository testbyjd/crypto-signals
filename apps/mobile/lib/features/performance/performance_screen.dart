import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/financial_disclaimer_notice.dart';
import '../../core/widgets/metric_charts.dart';
import '../../core/widgets/setup_chart.dart';
import '../../core/widgets/signal_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

class PerformanceScreen extends ConsumerStatefulWidget {
  const PerformanceScreen({super.key});

  @override
  ConsumerState<PerformanceScreen> createState() => _PerformanceScreenState();
}

class _PerformanceScreenState extends ConsumerState<PerformanceScreen> {
  String _range = '30d';

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(performanceProvider(_range));

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        // Display headings are set in a condensed face at a large size; letting
        // them scale to 2x overflowed the bar. The heading stays readable and
        // body copy is unaffected.
        title: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('PERFORMANCE'),
          ),
        ),
        actions: const [AppSettingsAction(), SizedBox(width: 6)],
      ),
      body: metricsAsync.when(
        loading: () => const LoadingSkeleton(lines: 9),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(performanceProvider(_range)),
        ),
        data: (metrics) => RefreshIndicator(
          color: AppColors.brandPrimary,
          onRefresh: () async => ref.invalidate(performanceProvider(_range)),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 7, 18, 32),
            children: [
              _RangeSelector(
                selected: _range,
                onSelected: (value) => setState(() => _range = value),
              ),
              const SizedBox(height: 14),
              if (metrics.completedCount == 0)
                _PerformanceEmptyState(metrics: metrics)
              else ...[
                _PerformanceHeadline(metrics: metrics),
                const SizedBox(height: 14),
                _PrimaryPerformanceChart(metrics: metrics),
                const SizedBox(height: 14),
                _DetailedAnalytics(metrics: metrics),
              ],
              const SizedBox(height: 14),
              CompactFinancialDisclaimerNotice(
                disclaimer: metrics.financialDisclaimer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformanceHeadline extends StatelessWidget {
  const _PerformanceHeadline({required this.metrics});

  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final returnColor = metrics.averageReturn > 0
        ? AppColors.positive
        : metrics.averageReturn < 0
            ? AppColors.negative
            : AppColors.textSecondary;
    return AppCard(
      semanticLabel:
          '${_dateRangeLabel(metrics.rangeLabel)}, completed sample ${metrics.completedCount}, '
          '${metrics.wins} wins, ${metrics.losses} losses, '
          'TP1 hit rate ${(metrics.tp1HitRate * 100).round()} percent, '
          'average normalized return ${metrics.averageReturn.toStringAsFixed(1)} percent',
      gradient: AppGradients.surfaceGlow,
      borderColor: AppColors.brandPrimary.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _dateRangeLabel(metrics.rangeLabel).toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.brandTealBright,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                'COMPLETED n=${metrics.completedCount}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 13),
          LayoutBuilder(
            builder: (context, _) {
              final stack = MediaQuery.textScalerOf(context).scale(1) > 1.35;
              final items = [
                _WinsLossesMetric(
                  wins: metrics.wins,
                  losses: metrics.losses,
                ),
                _HeadlineMetric(
                  label: 'TP1 hit rate',
                  value: '${(metrics.tp1HitRate * 100).round()}%',
                  detail:
                      '${metrics.tp1HitCount} of ${metrics.tp1Eligible}',
                  color: AppColors.positive,
                  icon: Icons.flag_outlined,
                ),
                _HeadlineMetric(
                  label: 'Avg normalized',
                  value:
                      '${metrics.averageReturn > 0 ? '+' : ''}${metrics.averageReturn.toStringAsFixed(1)}%',
                  detail: '${metrics.returnRecords.length} return records',
                  color: returnColor,
                  icon: metrics.averageReturn < 0
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                ),
              ];
              if (stack) {
                return Column(
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      items[index],
                      if (index != items.length - 1)
                        const Divider(height: 18),
                    ],
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < items.length; index++) ...[
                    Expanded(child: items[index]),
                    if (index != items.length - 1)
                      const SizedBox(width: 9),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WinsLossesMetric extends StatelessWidget {
  const _WinsLossesMetric({required this.wins, required this.losses});

  final int wins;
  final int losses;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$wins wins and $losses losses',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('WINS / LOSSES', style: TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Wrap(
            spacing: 5,
            children: [
              Text('↑ $wins', style: const TextStyle(color: AppColors.positive, fontSize: 18, fontWeight: FontWeight.w900)),
              Text('↓ $losses', style: const TextStyle(color: AppColors.negative, fontSize: 18, fontWeight: FontWeight.w900)),
            ],
          ),
          Text('completed outcomes', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _HeadlineMetric extends StatelessWidget {
  const _HeadlineMetric({
    required this.label,
    required this.value,
    required this.detail,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $value, $detail',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: const TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
          Text(detail, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _PrimaryPerformanceChart extends StatelessWidget {
  const _PrimaryPerformanceChart({required this.metrics});

  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      semanticLabel:
          'Normalized return chart for ${_dateRangeLabel(metrics.rangeLabel)} with ${metrics.returnRecords.length} records',
      gradient: AppGradients.surfaceGlow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NORMALIZED RETURN · ${_dateRangeLabel(metrics.rangeLabel).toUpperCase()}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (metrics.returnRecords.isEmpty)
            const PerformanceCurveEmptyState()
          else
            PerformanceCurve(outcomes: metrics.returnRecords),
        ],
      ),
    );
  }
}

class _PerformanceEmptyState extends StatelessWidget {
  const _PerformanceEmptyState({required this.metrics});

  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('performance-empty-state'),
      semanticLabel:
          'No completed setups in ${_dateRangeLabel(metrics.rangeLabel)}',
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      child: Column(
        children: [
          const Icon(Icons.hourglass_empty_rounded, color: AppColors.textMuted, size: 42),
          const SizedBox(height: 14),
          Text('No completed setups', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 7),
          Text(
            '${_dateRangeLabel(metrics.rangeLabel)} · sample n=0. Results will appear after a triggered setup reaches a completed outcome.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _DetailedAnalytics extends StatelessWidget {
  const _DetailedAnalytics({required this.metrics});

  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ExpansionTile(
        key: const Key('detailed-analytics'),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: const Icon(Icons.analytics_outlined, color: AppColors.brandTealBright),
        title: const Text('Detailed analytics'),
        subtitle: const Text('Segments, distribution, closed setups and method'),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        children: [
          const SectionHeader(title: 'Record details'),
          _RecordHeader(metrics: metrics),
          const SectionHeader(title: 'Core metrics'),
          _MetricGrid(metrics: metrics),
          const SectionHeader(title: 'Win / loss chart'),
          AppCard(
            semanticLabel:
                'Win loss chart: ${metrics.wins} wins, ${metrics.losses} headline losses, ${metrics.ambiguousCount} ambiguous',
            child: OutcomeBar(
              wins: metrics.wins,
              losses: metrics.outcomeDistribution[SignalOutcome.loss] ?? 0,
              ambiguous: metrics.ambiguousCount,
            ),
          ),
          const SectionHeader(title: 'Outcome distribution'),
          AppCard(
            semanticLabel:
                'Outcome distribution for ${_dateRangeLabel(metrics.rangeLabel)}',
            child: _OutcomeDistribution(metrics: metrics),
          ),
          const SectionHeader(title: 'Target hit rates'),
          AppCard(
            semanticLabel:
                'Target hit rates for ${_dateRangeLabel(metrics.rangeLabel)}',
            child: _TargetRates(metrics: metrics),
          ),
          const SectionHeader(title: 'Monthly breakdown'),
          _MonthlyBreakdown(outcomes: metrics.closedRecords),
          const SectionHeader(title: 'Long vs short'),
          _DirectionComparison(outcomes: metrics.closedRecords),
          const SectionHeader(title: 'Spot vs futures'),
          _MarketTypeComparison(metrics: metrics),
          const SectionHeader(title: 'Best & worst setup'),
          _BestWorst(outcomes: metrics.returnRecords),
          const SectionHeader(title: 'Recent closed signals'),
          if (metrics.recentClosed.isEmpty)
            const EmptyStateView(
              title: 'No recent closed setups',
              message:
                  'Closed signals will appear here without hiding losses or expiries.',
              icon: Icons.history_rounded,
            )
          else
            ...metrics.recentClosed.map(
              (outcome) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutcomeChip(outcome: outcome),
              ),
            ),
          const SectionHeader(title: 'Methodology & exclusions'),
          AppCard(
            semanticLabel:
                'Performance methodology version ${metrics.methodologyVersion} and exclusions disclosure',
            borderColor: AppColors.caution.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Methodology v${metrics.methodologyVersion}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 9),
                const Text(
                  'Ambiguous outcomes remain separate and are treated conservatively in headline metrics.',
                ),
                const Divider(height: 25),
                SelectableText(metrics.exclusionsNote),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeSelector extends StatelessWidget {
  const _RangeSelector({required this.selected, required this.onSelected});
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const ranges = [('7d', '7D'), ('30d', '30D'), ('90d', '90D'), ('all', 'ALL')];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (final range in ranges)
            Expanded(
              child: Semantics(
                button: true,
                selected: selected == range.$1,
                label: '${range.$2} performance range',
                child: InkWell(
                  onTap: () => onSelected(range.$1),
                  borderRadius: BorderRadius.circular(11),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    // Scales with the label so the range chips do not clip.
                    height: 40 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: selected == range.$1 ? AppGradients.brand : null,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      range.$2,
                      style: TextStyle(
                        color: selected == range.$1 ? AppColors.background : AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecordHeader extends StatelessWidget {
  const _RecordHeader({required this.metrics});
  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      semanticLabel:
          'Transparent track record, ${metrics.triggeredCount} triggered signals, '
          '${metrics.totalPublished} published, sample size ${metrics.completedCount} completed, '
          '${_dateRangeLabel(metrics.rangeLabel)}, methodology version ${metrics.methodologyVersion}',
      gradient: AppGradients.surfaceGlow,
      borderColor: AppColors.brandPrimary.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TRANSPARENT TRACK RECORD',
            style: TextStyle(color: AppColors.brandTealBright, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Triggered signals', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 3),
                    Text(
                      '${metrics.triggeredCount}',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 45),
                    ),
                  ],
                ),
              ),
              // The sample-size line is a required disclosure, so it must be
              // allowed to wrap rather than overflow off the card.
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _dateRangeLabel(metrics.rangeLabel),
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${metrics.totalPublished} published · '
                      'sample n=${metrics.completedCount} completed',
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.textMuted, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Date range: ${_dateRangeLabel(metrics.rangeLabel)} · Methodology v${metrics.methodologyVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});
  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Wins / Losses',
                value: '${metrics.wins} / ${metrics.losses}',
                subtitle: metrics.ambiguousCount > 0
                    ? 'n=${metrics.completedCount} · losses include '
                        '${metrics.ambiguousCount} ambiguous'
                    : 'Completed sample n=${metrics.completedCount}',
                icon: Icons.compare_arrows_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                title: 'TP1 hit rate',
                value: '${(metrics.tp1HitRate * 100).round()}%',
                subtitle: '${metrics.tp1HitCount} of ${metrics.tp1Eligible} triggered',
                icon: Icons.flag_outlined,
                valueColor: AppColors.positive,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Avg normalized return',
                value: metrics.returnRecords.isEmpty
                    ? 'Not available'
                    : '${metrics.averageReturn > 0 ? '+' : ''}${metrics.averageReturn.toStringAsFixed(1)}%',
                icon: Icons.show_chart_rounded,
                valueColor: metrics.returnRecords.isEmpty
                    ? AppColors.textSecondary
                    : metrics.averageReturn > 0
                    ? AppColors.positive
                    : metrics.averageReturn < 0
                        ? AppColors.negative
                        : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                title: 'Max losing streak',
                value: '${metrics.maxLosingStreak}',
                icon: Icons.south_east_rounded,
                valueColor: AppColors.negative,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _MetricCard(
          title: 'Ambiguous outcomes',
          value: '${metrics.ambiguousCount}',
          subtitle: 'Separately reported same-candle conflicts',
          icon: Icons.help_outline_rounded,
          valueColor: AppColors.caution,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.subtitle,
    this.valueColor,
  });

  final String title;
  final String value;
  final IconData icon;
  final String? subtitle;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      semanticLabel: '$title $value${subtitle == null ? '' : ', $subtitle'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: valueColor ?? AppColors.brandTealBright, size: 19),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _OutcomeDistribution extends StatelessWidget {
  const _OutcomeDistribution({required this.metrics});
  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < metrics.outcomeDistribution.entries.length; index++) ...[
          Builder(
            builder: (context) {
              final entry = metrics.outcomeDistribution.entries.elementAt(index);
              final color = _outcomeColor(entry.key);
              final icon = _outcomeIcon(entry.key);
              return Row(
                children: [
                  Icon(icon, color: color, size: 16),
                  const SizedBox(width: 9),
                  Expanded(child: Text(entry.key.label, style: Theme.of(context).textTheme.bodyMedium)),
                  Text('${entry.value}', style: TextStyle(color: color, fontWeight: FontWeight.w900)),
                ],
              );
            },
          ),
          if (index != metrics.outcomeDistribution.entries.length - 1) const Divider(height: 21),
        ],
      ],
    );
  }
}

class _TargetRates extends StatelessWidget {
  const _TargetRates({required this.metrics});
  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < metrics.targetHitRates.entries.length; index++) ...[
          Builder(
            builder: (context) {
              final entry = metrics.targetHitRates.entries.elementAt(index);
              final count = (entry.value * metrics.tp1Eligible).round();
              return Column(
                children: [
                  // The hit-rate line carries its sample count, which is a
                  // required disclosure, so it must wrap rather than clip.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.key, style: const TextStyle(color: AppColors.positive, fontWeight: FontWeight.w900)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          formatPercentWithCount(entry.value, count, metrics.tp1Eligible),
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: entry.value.clamp(0.0, 1.0).toDouble(),
                      backgroundColor: AppColors.surfaceInteractive,
                      color: AppColors.positive,
                    ),
                  ),
                ],
              );
            },
          ),
          if (index != metrics.targetHitRates.entries.length - 1) const SizedBox(height: 17),
        ],
      ],
    );
  }
}

class _MonthlyBreakdown extends StatelessWidget {
  const _MonthlyBreakdown({required this.outcomes});
  final List<ClosedSignalOutcome> outcomes;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<ClosedSignalOutcome>>{};
    for (final outcome in outcomes) {
      final key = DateFormat('MMM yyyy').format(outcome.closedAt.toLocal());
      groups.putIfAbsent(key, () => []).add(outcome);
    }
    if (groups.isEmpty) {
      return const AppCard(
        semanticLabel: 'Monthly breakdown unavailable',
        child: _UnavailableBreakdown(message: 'No monthly rows are available in this snapshot.'),
      );
    }
    return AppCard(
      semanticLabel: 'Monthly performance breakdown',
      child: Column(
        children: [
          for (var index = 0; index < groups.entries.length; index++) ...[
            Builder(
              builder: (context) {
                final entry = groups.entries.elementAt(index);
                final wins = entry.value.where((item) => item.outcome == SignalOutcome.win).length;
                final losses = entry.value.where((item) => item.outcome == SignalOutcome.loss).length;
                return Semantics(
                  label:
                      '${entry.key}, $wins wins, $losses losses, sample ${entry.value.length}',
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(entry.key, style: Theme.of(context).textTheme.titleMedium),
                      Text('↑ $wins wins', style: const TextStyle(color: AppColors.positive, fontWeight: FontWeight.w700)),
                      Text('↓ $losses losses', style: const TextStyle(color: AppColors.negative, fontWeight: FontWeight.w700)),
                      Text('n=${entry.value.length}', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                );
              },
            ),
            if (index != groups.entries.length - 1) const Divider(height: 22),
          ],
        ],
      ),
    );
  }
}

class _DirectionComparison extends StatelessWidget {
  const _DirectionComparison({required this.outcomes});
  final List<ClosedSignalOutcome> outcomes;

  @override
  Widget build(BuildContext context) {
    final longs = outcomes.where((item) => item.direction == SignalDirection.long).toList();
    final shorts = outcomes.where((item) => item.direction == SignalDirection.short).toList();
    return Row(
      children: [
        Expanded(child: _DirectionCard(label: 'LONG', outcomes: longs, icon: Icons.north_east_rounded, color: AppColors.brandTealBright)),
        const SizedBox(width: 10),
        Expanded(child: _DirectionCard(label: 'SHORT', outcomes: shorts, icon: Icons.south_east_rounded, color: AppColors.brandMagentaBright)),
      ],
    );
  }
}

class _DirectionCard extends StatelessWidget {
  const _DirectionCard({required this.label, required this.outcomes, required this.icon, required this.color});
  final String label;
  final List<ClosedSignalOutcome> outcomes;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final wins = outcomes.where((item) => item.outcome == SignalOutcome.win).length;
    final losses = outcomes.where((item) => item.outcome == SignalOutcome.loss).length;
    return AppCard(
      semanticLabel:
          '$label direction, $wins wins, $losses losses, sample ${outcomes.length}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          Text('$wins wins · $losses losses', style: Theme.of(context).textTheme.bodySmall),
          Text('sample n=${outcomes.length}', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _MarketTypeComparison extends StatelessWidget {
  const _MarketTypeComparison({required this.metrics});

  final PerformanceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final spot = _segmentFor(MarketType.spot);
    final futures = _segmentFor(MarketType.futures);
    final availableSegments = [spot, futures]
        .whereType<MarketTypePerformanceSegment>()
        .toList(growable: false);

    if (availableSegments.isEmpty) {
      return const AppCard(
        semanticLabel: 'Market comparison has not been returned by the API',
        child: _UnavailableBreakdown(
          message: 'Refresh to load the Spot and Futures comparison.',
        ),
      );
    }

    final sharedDisclosure = availableSegments.length == 2 &&
        availableSegments.first.methodologyVersion ==
            availableSegments.last.methodologyVersion &&
        availableSegments.first.exclusionsNote ==
            availableSegments.last.exclusionsNote;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: spot == null
                  ? const _MissingMarketTypeCard(
                      label: 'SPOT',
                      icon: Icons.hexagon_outlined,
                    )
                  : _MarketTypeCard(segment: spot),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: futures == null
                  ? const _MissingMarketTypeCard(
                      label: 'FUTURES',
                      icon: Icons.candlestick_chart_outlined,
                    )
                  : _MarketTypeCard(segment: futures),
            ),
          ],
        ),
        if (metrics.unclassifiedPublishedCount > 0) ...[
          const SizedBox(height: 10),
          AppCard(
            semanticLabel:
                '${metrics.unclassifiedPublishedCount} published records are unclassified and excluded from market segments',
            borderColor: AppColors.caution.withValues(alpha: 0.35),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.help_outline_rounded,
                  color: AppColors.caution,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '${metrics.unclassifiedPublishedCount} published '
                    '(${metrics.unclassifiedClosedCount} closed) '
                    '${metrics.unclassifiedPublishedCount == 1 ? 'record has' : 'records have'} '
                    'no trustworthy market type and '
                    '${metrics.unclassifiedPublishedCount == 1 ? 'is' : 'are'} excluded from both segments.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        AppCard(
          semanticLabel: 'Market segment methodology and exclusions',
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SEGMENT METHODOLOGY & EXCLUSIONS',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 7),
              if (sharedDisclosure) ...[
                Text(
                  'Spot + Futures · Methodology v${availableSegments.first.methodologyVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 5),
                Text(
                  availableSegments.first.exclusionsNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else
                for (var index = 0;
                    index < availableSegments.length;
                    index++) ...[
                  Text(
                    '${availableSegments[index].marketType.label} · Methodology v${availableSegments[index].methodologyVersion}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    availableSegments[index].exclusionsNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (index != availableSegments.length - 1)
                    const Divider(height: 20),
                ],
            ],
          ),
        ),
      ],
    );
  }

  MarketTypePerformanceSegment? _segmentFor(MarketType marketType) {
    for (final segment in metrics.marketTypeSegments) {
      if (segment.marketType == marketType) return segment;
    }

    return null;
  }
}

class _MarketTypeCard extends StatelessWidget {
  const _MarketTypeCard({required this.segment});

  final MarketTypePerformanceSegment segment;

  @override
  Widget build(BuildContext context) {
    final confirmedLosses =
        segment.outcomeDistribution[SignalOutcome.loss] ?? 0;
    final icon = segment.marketType == MarketType.spot
        ? Icons.hexagon_outlined
        : Icons.candlestick_chart_outlined;
    final accent = segment.marketType == MarketType.spot
        ? AppColors.brandTealBright
        : AppColors.brandMagentaBright;
    final status = !segment.sufficientData
        ? 'Insufficient data'
        : segment.winRate == null
            ? 'Rate unavailable'
            : '${(segment.winRate! * 100).round()}% win rate';

    return AppCard(
      semanticLabel:
          '${segment.marketType.label} market, $status, ${segment.wins} wins, '
          '$confirmedLosses confirmed losses, ${segment.ambiguousCount} ambiguous, '
          'sample ${segment.completedCount} completed of minimum '
          '${segment.minimumCompletedSetups}, ${_dateRangeLabel(segment.rangeLabel)}, '
          'methodology version ${segment.methodologyVersion}',
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(height: 8),
          Text(
            segment.marketType.label.toUpperCase(),
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            status,
            style: TextStyle(
              color: segment.sufficientData && segment.winRate != null
                  ? AppColors.textPrimary
                  : AppColors.caution,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                '↑ ${segment.wins} wins',
                style: const TextStyle(
                  color: AppColors.positive,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '↓ $confirmedLosses losses',
                style: const TextStyle(
                  color: AppColors.negative,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Sample n=${segment.completedCount} completed · '
            '${segment.totalPublished} published',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (!segment.sufficientData)
            Text(
              '${segment.completedCount} of '
              '${segment.minimumCompletedSetups} completed setups required',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          Text(
            _dateRangeLabel(segment.rangeLabel),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            'Ambiguous ${segment.ambiguousCount}',
            style: const TextStyle(color: AppColors.caution, fontSize: 12),
          ),
          Text(
            'Methodology v${segment.methodologyVersion}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _MissingMarketTypeCard extends StatelessWidget {
  const _MissingMarketTypeCard({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      semanticLabel: '$label segment was not returned by the API',
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.textMuted, size: 20),
          const SizedBox(height: 8),
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Refresh to load this segment.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BestWorst extends StatelessWidget {
  const _BestWorst({required this.outcomes});
  final List<ClosedSignalOutcome> outcomes;

  @override
  Widget build(BuildContext context) {
    if (outcomes.isEmpty) {
      return const AppCard(
        semanticLabel: 'Best and worst recent setup unavailable',
        child: _UnavailableBreakdown(
          message: 'No recent setup return values are available.',
        ),
      );
    }
    final sorted = [...outcomes]
      ..sort((a, b) => (parseDisplayPrice(b.normalizedReturn) ?? 0).compareTo(parseDisplayPrice(a.normalizedReturn) ?? 0));
    return Row(
      children: [
        Expanded(child: _SetupResult(label: 'BEST', outcome: sorted.first)),
        const SizedBox(width: 10),
        Expanded(child: _SetupResult(label: 'WORST', outcome: sorted.last)),
      ],
    );
  }
}

class _SetupResult extends StatelessWidget {
  const _SetupResult({required this.label, required this.outcome});
  final String label;
  final ClosedSignalOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final value = parseDisplayPrice(outcome.normalizedReturn) ?? 0;
    final color = value > 0
        ? AppColors.positive
        : value < 0
            ? AppColors.negative
            : AppColors.textSecondary;
    final icon = value > 0
        ? Icons.arrow_upward_rounded
        : value < 0
            ? Icons.arrow_downward_rounded
            : Icons.horizontal_rule_rounded;
    return AppCard(
      semanticLabel:
          '$label recent setup, ${outcome.pairLabel}, normalized return ${outcome.normalizedReturn}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, size: 16, color: color), const SizedBox(width: 5), Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.w900))]),
          const SizedBox(height: 9),
          Text(outcome.pairLabel, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(outcome.normalizedReturn, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _UnavailableBreakdown extends StatelessWidget {
  const _UnavailableBreakdown({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.data_exploration_outlined, color: AppColors.textMuted, size: 21),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}

String _dateRangeLabel(String range) => switch (range.toLowerCase()) {
      '7d' => 'Last 7 days',
      '30d' => 'Last 30 days',
      '90d' => 'Last 90 days',
      'all' || 'all-time' => 'All rebuilt history',
      _ => range,
    };

Color _outcomeColor(SignalOutcome outcome) => switch (outcome) {
      SignalOutcome.win => AppColors.positive,
      SignalOutcome.loss => AppColors.negative,
      SignalOutcome.ambiguous => AppColors.caution,
      _ => AppColors.textSecondary,
    };

IconData _outcomeIcon(SignalOutcome outcome) => switch (outcome) {
      SignalOutcome.win => Icons.arrow_upward_rounded,
      SignalOutcome.loss => Icons.arrow_downward_rounded,
      SignalOutcome.ambiguous => Icons.help_outline_rounded,
      SignalOutcome.expired => Icons.timer_off_outlined,
      SignalOutcome.cancelled => Icons.remove_circle_outline,
      SignalOutcome.notTriggered => Icons.horizontal_rule_rounded,
    };
