import 'package:flutter/material.dart';

import '../../data/models/enums.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common_widgets.dart';
import 'metric_charts.dart';
import 'setup_chart.dart';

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
    final isLong = signal.direction == SignalDirection.long;
    final directionTone = isLong ? BadgeTone.brand : BadgeTone.magenta;
    final statusTone = switch (signal.status) {
      SignalStatus.targetHit => BadgeTone.positive,
      SignalStatus.stopHit => BadgeTone.negative,
      SignalStatus.expired || SignalStatus.cancelled || SignalStatus.ambiguous =>
        BadgeTone.caution,
      _ => BadgeTone.brand,
    };

    return AppCard(
      onTap: onTap,
      semanticLabel:
          '${signal.instrument.pairLabel}, ${signal.instrument.exchange}, '
          '${signal.direction.label}, ${signal.status.label}, ${signal.riskLevel.label} risk',
      padding: EdgeInsets.all(compact ? 14 : 16),
      gradient: compact ? AppGradients.surfaceGlow : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CoinAvatar(symbol: signal.instrument.symbol, size: compact ? 38 : 44),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      signal.instrument.pairLabel,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: compact ? 18 : 20,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${signal.instrument.exchange.toUpperCase()}  ·  ${signal.timeframe}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.75,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: signal.instrument.marketType?.label ?? 'Unclassified',
                icon: switch (signal.instrument.marketType) {
                  MarketType.spot => Icons.hexagon_outlined,
                  MarketType.futures => Icons.candlestick_chart_outlined,
                  null => Icons.help_outline_rounded,
                },
                tone: BadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              StatusBadge(
                label: signal.direction.label,
                icon: isLong ? Icons.north_east_rounded : Icons.south_east_rounded,
                tone: directionTone,
              ),
              StatusBadge(
                label: signal.status.label,
                icon: _statusIcon(signal.status),
                tone: statusTone,
              ),
              StatusBadge(
                label: '${signal.riskLevel.label} risk',
                icon: Icons.shield_outlined,
                tone: BadgeTone.caution,
              ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.backgroundRaised,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: LabelValue(
                      label: 'Entry zone',
                      value: signal.entryZoneLabel,
                      icon: Icons.horizontal_rule,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: LabelValue(
                      label: 'TP1 target',
                      value: signal.nearestTarget,
                      valueColor: AppColors.positive,
                      icon: Icons.flag_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: LabelValue(
                      label: 'Stop loss',
                      value: signal.stopLoss,
                      valueColor: AppColors.negative,
                      icon: Icons.block_outlined,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SetupProgress(signal: signal),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(Icons.schedule, size: 13, color: AppColors.textMuted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Published ${formatRelativeAge(signal.publishedAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (onTap != null)
                const Row(
                  children: [
                    Text(
                      'VIEW SETUP',
                      style: TextStyle(
                        color: AppColors.brandTealBright,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.brandTealBright),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

IconData _statusIcon(SignalStatus status) => switch (status) {
      SignalStatus.published => Icons.radio_button_checked,
      SignalStatus.entryTriggered => Icons.bolt_rounded,
      SignalStatus.targetHit => Icons.check_circle_outline,
      SignalStatus.stopHit => Icons.cancel_outlined,
      SignalStatus.expired => Icons.timer_off_outlined,
      SignalStatus.cancelled => Icons.remove_circle_outline,
      SignalStatus.ambiguous => Icons.help_outline,
    };

class TickerChip extends StatelessWidget {
  const TickerChip({super.key, required this.ticker, this.wide = false});

  final Ticker ticker;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final movement = double.tryParse(ticker.changePercent24h.trim().replaceFirst('+', '')) ?? 0;
    final positive = movement > 0;
    final negative = movement < 0;
    final color = positive
        ? AppColors.positive
        : negative
            ? AppColors.negative
            : AppColors.textSecondary;
    final movementLabel = movement == 0 ? ticker.changePercent24h : signedChangeLabel(ticker.changePercent24h);
    final base = ticker.symbol.replaceAll('USDT', '');
    return Semantics(
      label:
          '$base price ${ticker.price}, 24 hour change $movementLabel percent',
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          gradient: AppGradients.surfaceGlow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CoinAvatar(symbol: ticker.symbol, size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(base, style: Theme.of(context).textTheme.labelLarge),
                      const Text(
                        'USDT · 24H',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.65,
                        ),
                      ),
                    ],
                  ),
                ),
                if (wide)
                  ChangeTrend(change: ticker.changePercent24h, symbol: base),
              ],
            ),
            const SizedBox(height: 11),
            Text(
              ticker.price,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Icon(
                  positive
                      ? Icons.arrow_upward_rounded
                      : negative
                          ? Icons.arrow_downward_rounded
                          : Icons.horizontal_rule_rounded,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 3),
                // The percentage must stay fully readable: scale it down before
                // truncating, because an ellipsised "+1...." tells the user
                // nothing about how the market moved.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$movementLabel%',
                      maxLines: 1,
                      style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                ),
                if (!wide) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: ChangeTrend(
                      change: ticker.changePercent24h,
                      symbol: base,
                      width: 54,
                      height: 24,
                    ),
                  ),
                ],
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
    final color = switch (outcome.outcome) {
      SignalOutcome.win => AppColors.positive,
      SignalOutcome.loss => AppColors.negative,
      SignalOutcome.ambiguous => AppColors.caution,
      _ => AppColors.textSecondary,
    };

    return AppCard(
      semanticLabel:
          '${outcome.pairLabel}, ${outcome.direction.label}, ${outcome.outcome.label}, '
          'normalized return ${outcome.normalizedReturn}',
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          CoinAvatar(symbol: outcome.pairLabel, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(outcome.pairLabel, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 3),
                Text(
                  '${outcome.direction.label.toUpperCase()} · ${formatRelativeAge(outcome.closedAt)}',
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
                icon: outcome.outcome == SignalOutcome.win
                    ? Icons.arrow_upward_rounded
                    : outcome.outcome == SignalOutcome.loss
                        ? Icons.arrow_downward_rounded
                        : Icons.horizontal_rule,
                tone: tone,
              ),
              const SizedBox(height: 5),
              Text(
                outcome.normalizedReturn,
                style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
