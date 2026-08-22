import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/signal_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/repositories/fixture_repository.dart';

class PerformanceScreen extends ConsumerStatefulWidget {
  const PerformanceScreen({super.key});

  @override
  ConsumerState<PerformanceScreen> createState() => _PerformanceScreenState();
}

class _PerformanceScreenState extends ConsumerState<PerformanceScreen> {
  String _range = '30d';
  MarketType? _marketType;
  SignalDirection? _direction;

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(performanceProvider(_range));

    return Scaffold(
      appBar: AppBar(title: const Text('Performance')),
      body: metricsAsync.when(
        loading: () => const LoadingSkeleton(lines: 8),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(performanceProvider(_range)),
        ),
        data: (metrics) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('7d'),
                  selected: _range == '7d',
                  onSelected: (_) => setState(() => _range = '7d'),
                ),
                ChoiceChip(
                  label: const Text('30d'),
                  selected: _range == '30d',
                  onSelected: (_) => setState(() => _range = '30d'),
                ),
                ChoiceChip(
                  label: const Text('90d'),
                  selected: _range == '90d',
                  onSelected: (_) => setState(() => _range = '90d'),
                ),
                FilterChip(
                  label: Text(_marketType?.label ?? 'All markets'),
                  selected: _marketType != null,
                  onSelected: (_) => setState(
                    () => _marketType = _marketType == null ? MarketType.spot : null,
                  ),
                ),
                FilterChip(
                  label: Text(_direction?.label ?? 'All directions'),
                  selected: _direction != null,
                  onSelected: (_) => setState(
                    () => _direction =
                        _direction == null ? SignalDirection.long : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Triggered signals',
              value: '${metrics.triggeredCount}',
              subtitle: '${metrics.totalPublished} published in range',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    title: 'Wins / Losses',
                    value: '${metrics.wins} / ${metrics.losses}',
                    subtitle: 'Closed triggered setups',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    title: 'TP1 hit rate',
                    value: formatPercentWithCount(
                      metrics.tp1HitRate,
                      metrics.tp1HitCount,
                      metrics.tp1Eligible,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    title: 'Avg normalized return',
                    value: '${metrics.averageReturn.toStringAsFixed(1)}%',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    title: 'Max losing streak',
                    value: '${metrics.maxLosingStreak}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _MetricCard(
              title: 'Ambiguous outcomes',
              value: '${metrics.ambiguousCount}',
              subtitle: 'Same-candle conflicts requiring review',
            ),
            SectionHeader(title: 'Outcome distribution'),
            AppCard(
              child: Column(
                children: metrics.outcomeDistribution.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MetricRow(
                      label: entry.key.label,
                      value: '${entry.value}',
                    ),
                  );
                }).toList(),
              ),
            ),
            SectionHeader(title: 'Target hit rates'),
            AppCard(
              child: Column(
                children: metrics.targetHitRates.entries.map((entry) {
                  final count = (entry.value * metrics.triggeredCount).round();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MetricRow(
                      label: entry.key,
                      value: formatPercentWithCount(
                        entry.value,
                        count,
                        metrics.triggeredCount,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            SectionHeader(title: 'Recent closed signals'),
            ...metrics.recentClosed.map(
              (outcome) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutcomeChip(outcome: outcome),
              ),
            ),
            SectionHeader(title: 'Methodology & exclusions'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Methodology v${metrics.methodologyVersion}'),
                  const SizedBox(height: 8),
                  Text(metrics.exclusionsNote),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    this.subtitle,
  });

  final String title;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          Semantics(
            label: '$title $value',
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleMedium,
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
