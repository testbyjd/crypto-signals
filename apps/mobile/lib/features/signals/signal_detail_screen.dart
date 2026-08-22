import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/repositories/fixture_repository.dart';

class SignalDetailScreen extends ConsumerWidget {
  const SignalDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scenario = ref.watch(fixtureScenarioProvider);

    if (scenario == FixtureScenario.loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Signal detail')),
        body: const LoadingSkeleton(lines: 8),
      );
    }

    if (scenario == FixtureScenario.error) {
      return Scaffold(
        appBar: AppBar(title: const Text('Signal detail')),
        body: ErrorStateView(
          message: 'Unable to load signal detail.',
          onRetry: () => ref.invalidate(signalDetailProvider(slug)),
        ),
      );
    }

    final detail = ref.watch(signalDetailProvider(slug));

    if (detail == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Signal detail')),
        body: const EmptyStateView(
          title: 'Signal not found',
          message: 'This setup is not available in the current fixture set.',
        ),
      );
    }

    final summary = detail.summary;
    final directionTone = summary.direction == SignalDirection.long
        ? BadgeTone.positive
        : BadgeTone.negative;

    return Scaffold(
      appBar: AppBar(title: const Text('Signal detail')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.instrument.pairLabel,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text('${summary.instrument.exchange} • ${summary.instrument.marketType.label}'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusBadge(
                      label: summary.direction.label,
                      icon: summary.direction == SignalDirection.long
                          ? Icons.north_east
                          : Icons.south_east,
                      tone: directionTone,
                    ),
                    StatusBadge(
                      label: summary.status.label,
                      icon: Icons.flag_outlined,
                      tone: BadgeTone.brand,
                    ),
                    StatusBadge(
                      label: '${summary.riskLevel.label} risk',
                      icon: Icons.warning_amber_outlined,
                      tone: BadgeTone.caution,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'ID ${summary.id}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Current price', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  detail.currentPrice,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Updated ${formatLocalTimestamp(detail.priceUpdatedAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          SectionHeader(title: 'Setup levels'),
          AppCard(
            child: Column(
              children: [
                MetricRow(
                  label: 'Entry zone',
                  value: summary.entryZoneLabel,
                ),
                const SizedBox(height: 8),
                for (final target in detail.targets) ...[
                  MetricRow(
                    label: 'Target ${target.sequence}',
                    value: target.price,
                  ),
                  const SizedBox(height: 8),
                ],
                MetricRow(label: 'Stop loss', value: summary.stopLoss),
                const SizedBox(height: 8),
                MetricRow(
                  label: 'Expires',
                  value: formatUtcTimestamp(summary.expiresAt),
                ),
                const SizedBox(height: 8),
                MetricRow(label: 'Timeframe', value: summary.timeframe),
              ],
            ),
          ),
          SectionHeader(title: 'Progress'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: summary.progressPercent.clamp(0, 1),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(summary.progressPercent * 100).toStringAsFixed(0)}% toward nearest target',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          if (detail.revisions.isNotEmpty) ...[
            SectionHeader(title: 'Revisions'),
            ...detail.revisions.map(
              (revision) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Revision ${revision.revisionNumber}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(revision.reason),
                      const SizedBox(height: 8),
                      Text(
                        'Original stop ${detail.originalStopLoss} → revised ${summary.stopLoss}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          SectionHeader(title: 'Rationale'),
          AppCard(child: Text(detail.rationale)),
          SectionHeader(title: 'Event timeline'),
          ...detail.events.map(
            (event) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      event.isRevision ? Icons.edit_note : Icons.timeline,
                      color: event.isRevision ? Colors.amber : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.type.label,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(formatUtcTimestamp(event.occurredAt)),
                          if (event.marketPrice != null) ...[
                            const SizedBox(height: 4),
                            Text('Market ${event.marketPrice}'),
                          ],
                          if (event.reason != null) ...[
                            const SizedBox(height: 4),
                            Text(event.reason!),
                          ],
                          Text(
                            'Source: ${event.source}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SectionHeader(title: 'Methodology'),
          AppCard(
            child: Text(
              'Outcomes follow methodology v${detail.methodologyVersion}. '
              'Published values are append-only; corrections appear as visible revisions in the timeline.',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.ios_share),
                  label: const Text('Share setup'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.gavel_outlined),
                  label: const Text('Risk disclosure'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
