import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/repository_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../data/models/enums.dart';

class SignalDetailScreen extends ConsumerWidget {
  const SignalDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(signalDetailProvider(slug));

    return Scaffold(
      appBar: AppBar(title: const Text('Signal detail')),
      body: detailAsync.when(
        loading: () => const LoadingSkeleton(lines: 8),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(signalDetailProvider(slug)),
        ),
        data: (detail) {
          if (detail == null) {
            return const EmptyStateView(
              title: 'Signal not found',
              message: 'This setup is not available right now.',
            );
          }

          final summary = detail.summary;
          final directionTone = summary.direction == SignalDirection.long
              ? BadgeTone.positive
              : BadgeTone.negative;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.instrument.pairLabel,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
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
                          label: summary.riskLevel.label,
                          icon: Icons.speed,
                          tone: BadgeTone.caution,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SectionHeader(title: 'Setup levels'),
              AppCard(
                child: Column(
                  children: [
                    MetricRow(label: 'Entry zone', value: summary.entryZoneLabel),
                    MetricRow(label: 'Stop loss', value: summary.stopLoss),
                    MetricRow(label: 'Nearest target', value: summary.nearestTarget),
                    MetricRow(label: 'Timeframe', value: summary.timeframe),
                    MetricRow(
                      label: 'Expires',
                      value: formatLocalTimestamp(summary.expiresAt),
                    ),
                  ],
                ),
              ),
              SectionHeader(title: 'Targets'),
              AppCard(
                child: Column(
                  children: detail.targets
                      .map(
                        (target) => MetricRow(
                          label: 'TP${target.sequence}',
                          value: target.price,
                        ),
                      )
                      .toList(),
                ),
              ),
              SectionHeader(title: 'Rationale'),
              AppCard(child: Text(detail.rationale)),
              SectionHeader(title: 'Lifecycle timeline'),
              ...detail.events.map(
                (event) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(event.type.label),
                        const SizedBox(height: 4),
                        Text(
                          formatLocalTimestamp(event.occurredAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (event.marketPrice != null) ...[
                          const SizedBox(height: 4),
                          Text('Market price: ${event.marketPrice}'),
                        ],
                        if (event.reason != null) ...[
                          const SizedBox(height: 4),
                          Text(event.reason!),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
