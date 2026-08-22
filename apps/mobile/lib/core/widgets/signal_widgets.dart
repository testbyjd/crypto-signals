import 'package:flutter/material.dart';

import '../../data/models/enums.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common_widgets.dart';

class SignalCard extends StatelessWidget {
  const SignalCard({
    super.key,
    required this.signal,
    this.onTap,
    this.compact = false,
  });

  final SignalSummary signal;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final directionTone = signal.direction == SignalDirection.long
        ? BadgeTone.positive
        : BadgeTone.negative;

    final statusTone = switch (signal.status) {
      SignalStatus.targetHit => BadgeTone.positive,
      SignalStatus.stopHit => BadgeTone.negative,
      SignalStatus.expired || SignalStatus.cancelled => BadgeTone.caution,
      SignalStatus.ambiguous => BadgeTone.caution,
      _ => BadgeTone.brand,
    };

    return AppCard(
      onTap: onTap,
      semanticLabel:
          '${signal.instrument.pairLabel} ${signal.direction.label} ${signal.status.label}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  signal.instrument.pairLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusBadge(
                label: signal.instrument.marketType.label,
                icon: Icons.layers_outlined,
                tone: BadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            signal.instrument.exchange,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: signal.direction.label,
                icon: signal.direction == SignalDirection.long
                    ? Icons.north_east
                    : Icons.south_east,
                tone: directionTone,
              ),
              StatusBadge(
                label: signal.status.label,
                icon: Icons.flag_outlined,
                tone: statusTone,
              ),
              StatusBadge(
                label: '${signal.riskLevel.label} risk',
                icon: Icons.warning_amber_outlined,
                tone: BadgeTone.caution,
              ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 16),
            MetricRow(
              label: 'Entry zone',
              value: signal.entryZoneLabel,
              semanticLabel: 'Entry zone ${signal.entryZoneLabel}',
            ),
            const SizedBox(height: 8),
            MetricRow(
              label: 'Nearest target',
              value: signal.nearestTarget,
              semanticLabel: 'Nearest target ${signal.nearestTarget}',
            ),
            const SizedBox(height: 8),
            MetricRow(
              label: 'Stop loss',
              value: signal.stopLoss,
              semanticLabel: 'Stop loss ${signal.stopLoss}',
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: signal.progressPercent.clamp(0, 1),
                minHeight: 6,
                backgroundColor: AppColors.surfaceElevated,
                color: AppColors.brandPrimary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Published ${formatRelativeAge(signal.publishedAt)} • ${signal.timeframe}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class TickerChip extends StatelessWidget {
  const TickerChip({super.key, required this.ticker});

  final Ticker ticker;

  @override
  Widget build(BuildContext context) {
    final positive = isPositiveChange(ticker.changePercent24h);
    final color = positive ? AppColors.positive : AppColors.negative;

    return Semantics(
      label:
          '${ticker.symbol} price ${ticker.price}, 24 hour change ${ticker.changePercent24h} percent',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ticker.symbol.replaceAll('USDT', '/USDT'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Text(
              ticker.price,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  positive ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 4),
                Text(
                  '${signedChangeLabel(ticker.changePercent24h)}%',
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OutcomeChip extends StatelessWidget {
  const OutcomeChip({super.key, required this.outcome});

  final ClosedSignalOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final tone = switch (outcome.outcome) {
      SignalOutcome.win => BadgeTone.positive,
      SignalOutcome.loss => BadgeTone.negative,
      SignalOutcome.ambiguous => BadgeTone.caution,
      _ => BadgeTone.neutral,
    };

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(outcome.pairLabel, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  '${outcome.direction.label} • ${formatRelativeAge(outcome.closedAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(
                label: outcome.outcome.label,
                icon: Icons.insights_outlined,
                tone: tone,
              ),
              const SizedBox(height: 6),
              Text(
                outcome.normalizedReturn,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
