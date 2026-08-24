import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/candlestick_chart.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/financial_disclaimer_notice.dart';
import '../../core/widgets/setup_chart.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

enum _DetailSection { overview, chart, history }

class SignalDetailScreen extends ConsumerStatefulWidget {
  const SignalDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<SignalDetailScreen> createState() =>
      _SignalDetailScreenState();
}

class _SignalDetailScreenState extends ConsumerState<SignalDetailScreen> {
  _DetailSection _section = _DetailSection.overview;

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(signalDetailProvider(widget.slug));
    final candlesAsync = ref.watch(signalCandlesProvider(widget.slug));
    final legalAsync = ref.watch(legalContentProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Signal detail'),
        actions: [
          IconButton(
            tooltip: 'Copy signal link',
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text: 'cryptosignals://app/signals/${widget.slug}',
                ),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Signal link copied')),
                );
              }
            },
            icon: const Icon(Icons.ios_share_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: detailAsync.when(
        loading: () => const LoadingSkeleton(lines: 9),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () =>
              ref.invalidate(signalDetailProvider(widget.slug)),
        ),
        data: (detail) {
          if (detail == null) {
            return const EmptyStateView(
              title: 'Signal not found',
              message: 'This setup is not available right now.',
              icon: Icons.manage_search_rounded,
            );
          }

          final candleSnapshot = candlesAsync.asData?.value.marketSnapshot;
          final reconciledDetail = candleSnapshot == null
              ? detail
              : detail.withMarketSnapshot(candleSnapshot);
          final summary = reconciledDetail.summary;
          final legal = legalAsync.asData?.value;
          final riskReward = setupRiskReward(summary, reconciledDetail.targets);
          final tp1 = reconciledDetail.targets.isEmpty
              ? summary.nearestTarget
              : reconciledDetail.targets.first.price;
          final potentialGain = setupPotentialPercent(signal: summary, price: tp1);
          final potentialLoss = setupPotentialPercent(signal: summary, price: summary.stopLoss);
          final observedPrices = reconciledDetail.events
              .map((event) => event.marketPrice)
              .whereType<String>()
              .toList();
          final latestEventAt = reconciledDetail.events.isEmpty
              ? null
              : reconciledDetail.events
                  .map((event) => event.occurredAt)
                  .reduce((latest, value) => value.isAfter(latest) ? value : latest);
          final hasCurrentSnapshot = latestEventAt == null ||
              reconciledDetail.priceUpdatedAt.isAfter(latestEventAt);

          return RefreshIndicator(
            color: AppColors.brandPrimary,
            onRefresh: () async {
              ref.invalidate(signalDetailProvider(widget.slug));
              ref.invalidate(signalCandlesProvider(widget.slug));
              await Future.wait([
                ref.read(signalDetailProvider(widget.slug).future),
                ref.read(signalCandlesProvider(widget.slug).future),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
              children: [
                _SignalHero(
                  detail: reconciledDetail,
                  hasCurrentSnapshot: hasCurrentSnapshot,
                ),
                const SizedBox(height: 12),
                _DetailSectionSelector(
                  selected: _section,
                  onSelected: (section) =>
                      setState(() => _section = section),
                ),
                const SizedBox(height: 12),
                ...switch (_section) {
                  _DetailSection.overview => [
                      _EssentialSetupCard(
                        key: const Key('signal-overview-essentials'),
                        detail: reconciledDetail,
                        tp1: tp1,
                        riskReward: riskReward,
                        potentialGain: potentialGain,
                        potentialLoss: potentialLoss,
                      ),
                      const SectionHeader(title: 'Published setup'),
                      _PublishedSnapshot(detail: reconciledDetail),
                      const SectionHeader(title: 'All targets'),
                      _TargetsCard(targets: reconciledDetail.targets),
                      const SizedBox(height: 14),
                      CompactFinancialDisclaimerNotice(
                        disclaimer: reconciledDetail.financialDisclaimer,
                      ),
                    ],
                  _DetailSection.chart => [
                      AppCard(
                        semanticLabel:
                            'Real OHLC chart with published setup overlays for ${summary.instrument.pairLabel}',
                        padding: const EdgeInsets.all(12),
                        borderColor:
                            AppColors.brandPrimary.withValues(alpha: 0.34),
                        gradient: AppGradients.surfaceGlow,
                        child: Column(
                          children: [
                            _SignalMarketChart(
                              detail: reconciledDetail,
                              candlesAsync: candlesAsync,
                              observedPrices: observedPrices,
                              hasCurrentSnapshot: hasCurrentSnapshot,
                              height: MediaQuery.sizeOf(context).height < 820
                                  ? 300
                                  : 360,
                            ),
                            const SizedBox(height: 14),
                            SetupProgress(signal: summary),
                          ],
                        ),
                      ),
                    ],
                  _DetailSection.history => [
                      Text(
                        'HISTORY & TRANSPARENCY',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 10),
                      AppCard(
                        semanticLabel:
                            'Published rationale, ${reconciledDetail.rationale}',
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.format_quote_rounded,
                              color: AppColors.brandMagentaBright,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'PUBLISHED RATIONALE',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    reconciledDetail.rationale,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SectionHeader(title: 'Lifecycle timeline'),
                      AppCard(
                        semanticLabel:
                            'Lifecycle timeline with ${reconciledDetail.events.length} events',
                        child: Column(
                          children: [
                            for (var index = 0;
                                index < reconciledDetail.events.length;
                                index++)
                              _TimelineEvent(
                                event: reconciledDetail.events[index],
                                isLast: index ==
                                    reconciledDetail.events.length - 1,
                              ),
                          ],
                        ),
                      ),
                      if (reconciledDetail.revisions.isNotEmpty) ...[
                        const SectionHeader(title: 'Published revisions'),
                        ...reconciledDetail.revisions.map(
                          (revision) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _RevisionCard(revision: revision),
                          ),
                        ),
                      ],
                      const SectionHeader(title: 'Public record'),
                      _TransparencyCard(
                        detail: reconciledDetail,
                        legal: legal,
                      ),
                    ],
                },
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailSectionSelector extends StatelessWidget {
  const _DetailSectionSelector({
    required this.selected,
    required this.onSelected,
  });

  final _DetailSection selected;
  final ValueChanged<_DetailSection> onSelected;

  @override
  Widget build(BuildContext context) {
    const labels = {
      _DetailSection.overview: 'Overview',
      _DetailSection.chart: 'Chart',
      _DetailSection.history: 'History & transparency',
    };
    return Semantics(
      container: true,
      label: 'Signal detail sections',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final section in _DetailSection.values) ...[
              ChoiceChip(
                key: ValueKey('signal-section-${section.name}'),
                label: Text(labels[section]!),
                selected: selected == section,
                onSelected: (_) => onSelected(section),
              ),
              if (section != _DetailSection.values.last)
                const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _EssentialSetupCard extends StatelessWidget {
  const _EssentialSetupCard({
    super.key,
    required this.detail,
    required this.tp1,
    required this.riskReward,
    required this.potentialGain,
    required this.potentialLoss,
  });

  final SignalDetail detail;
  final String tp1;
  final double riskReward;
  final double potentialGain;
  final double potentialLoss;

  @override
  Widget build(BuildContext context) {
    final summary = detail.summary;
    return AppCard(
      semanticLabel:
          'Overview levels, entry ${summary.entryZoneLabel}, TP1 $tp1, '
          'stop loss ${summary.stopLoss}, potential gain ${potentialGain.toStringAsFixed(2)} percent, '
          'potential loss ${potentialLoss.toStringAsFixed(2)} percent',
      padding: const EdgeInsets.all(13),
      borderColor: AppColors.brandPrimary.withValues(alpha: 0.34),
      gradient: AppGradients.surfaceGlow,
      child: Column(
        children: [
          _EssentialLevels(
            entry: summary.entryZoneLabel,
            tp1: tp1,
            stopLoss: summary.stopLoss,
          ),
          const Divider(height: 22),
          _SetupMetrics(
            riskReward: riskReward,
            potentialGain: potentialGain,
            potentialLoss: potentialLoss,
          ),
        ],
      ),
    );
  }
}

class _EssentialLevels extends StatelessWidget {
  const _EssentialLevels({
    required this.entry,
    required this.tp1,
    required this.stopLoss,
  });

  final String entry;
  final String tp1;
  final String stopLoss;

  @override
  Widget build(BuildContext context) {
    final items = [
      LabelValue(label: 'Entry zone', value: entry),
      LabelValue(label: 'TP1', value: tp1, valueColor: AppColors.positive),
      LabelValue(
        label: 'Stop loss',
        value: stopLoss,
        valueColor: AppColors.negative,
      ),
    ];
    if (MediaQuery.textScalerOf(context).scale(1) > 1.35) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < items.length; index++) ...[
            items[index],
            if (index != items.length - 1) const SizedBox(height: 9),
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: items[0]),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: items[1]),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: items[2]),
      ],
    );
  }
}

class _TransparencyCard extends StatelessWidget {
  const _TransparencyCard({required this.detail, required this.legal});

  final SignalDetail detail;
  final LegalContent? legal;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      semanticLabel:
          'Immutable public signal ID ${detail.summary.id}, methodology version ${detail.methodologyVersion}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.brandTealBright,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: SelectableText(
                  'Immutable public ID · ${detail.summary.id}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Methodology v${detail.methodologyVersion}'),
          const SizedBox(height: 7),
          const Text(
            'Published values are timestamped before the outcome. Current price, lifecycle events and revisions remain visibly separate.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: legal?.riskDisclosureUrl.isNotEmpty == true
                    ? () => launchUrl(
                          Uri.parse(legal!.riskDisclosureUrl),
                          mode: LaunchMode.externalApplication,
                        )
                    : null,
                icon: const Icon(Icons.shield_outlined, size: 17),
                label: const Text('Risk disclosure'),
              ),
              OutlinedButton.icon(
                onPressed: legal?.methodologyUrl.isNotEmpty == true
                    ? () => launchUrl(
                          Uri.parse(legal!.methodologyUrl),
                          mode: LaunchMode.externalApplication,
                        )
                    : null,
                icon: const Icon(Icons.fact_check_outlined, size: 17),
                label: const Text('Methodology'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SignalMarketChart extends StatelessWidget {
  const _SignalMarketChart({
    required this.detail,
    required this.candlesAsync,
    required this.observedPrices,
    required this.hasCurrentSnapshot,
    required this.height,
  });

  final SignalDetail detail;
  final AsyncValue<SignalCandleSeries> candlesAsync;
  final List<String> observedPrices;
  final bool hasCurrentSnapshot;
  final double height;

  @override
  Widget build(BuildContext context) {
    return candlesAsync.when(
      loading: () => _SetupDiagramFallback(
        detail: detail,
        observedPrices: observedPrices,
        hasCurrentSnapshot: hasCurrentSnapshot,
        height: height,
        title: 'Loading verified candles',
        message: 'Setup levels are shown until the OHLC range has been checked.',
        icon: Icons.hourglass_top_rounded,
      ),
      error: (error, _) => _SetupDiagramFallback(
        detail: detail,
        observedPrices: observedPrices,
        hasCurrentSnapshot: hasCurrentSnapshot,
        height: height,
        title: 'Candles unavailable',
        message: 'The market-data request failed. Showing the setup-level diagram instead.',
        icon: Icons.cloud_off_outlined,
      ),
      data: (series) {
        if (!series.canRenderCandles) {
          final incomplete = series.available && !series.complete;
          final missing = series.missingCandleCount;
          return _SetupDiagramFallback(
            detail: detail,
            observedPrices: observedPrices,
            hasCurrentSnapshot: hasCurrentSnapshot,
            height: height,
            title: incomplete ? 'OHLC range incomplete' : 'Candles unavailable',
            message: incomplete
                ? '$missing ${missing == 1 ? 'candle is' : 'candles are'} missing. Gaps were not filled; the setup-level diagram is shown.'
                : (series.message ?? 'No verified candle range is available. Showing setup levels only.'),
            icon: incomplete ? Icons.broken_image_outlined : Icons.candlestick_chart_outlined,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MarketDataNotice(series: series),
            const SizedBox(height: 10),
            CandlestickChart(
              signal: detail.summary,
              targets: detail.targets,
              series: series,
              timestampMarkers: _timestampMarkers(detail),
              height: height,
            ),
          ],
        );
      },
    );
  }

  List<ChartTimestampMarker> _timestampMarkers(SignalDetail signalDetail) {
    final markers = <ChartTimestampMarker>[
      ChartTimestampMarker(
        label: 'PUBLISHED',
        timestamp: signalDetail.summary.publishedAt,
      ),
      for (final event in signalDetail.events)
        if (event.type != SignalEventType.targetHit)
        ChartTimestampMarker(
          label: switch (event.type) {
            SignalEventType.published => 'PUBLISHED',
            SignalEventType.entryTriggered => 'ENTRY',
            SignalEventType.targetHit => 'TARGET HIT',
            SignalEventType.stopHit => 'STOP HIT',
            SignalEventType.expired => 'EXPIRED',
            SignalEventType.cancelled => 'CANCELLED',
            SignalEventType.correction => 'CORRECTION',
            SignalEventType.manualOverride => 'OVERRIDE',
            SignalEventType.ambiguous => 'AMBIGUOUS',
          },
          timestamp: event.occurredAt,
        ),
      for (final target in signalDetail.targets)
        if (target.hitAt != null)
          ChartTimestampMarker(
            label: 'TP${target.sequence} HIT',
            timestamp: target.hitAt!,
          ),
      ChartTimestampMarker(
        label: 'EXPIRES',
        timestamp: signalDetail.summary.expiresAt,
      ),
    ];
    final seen = <String>{};
    return markers.where((marker) {
      final key = '${marker.label}:${marker.timestamp.toUtc().toIso8601String()}';
      return seen.add(key);
    }).toList(growable: false);
  }
}

class _MarketDataNotice extends StatelessWidget {
  const _MarketDataNotice({required this.series});

  final SignalCandleSeries series;

  @override
  Widget build(BuildContext context) {
    final needsAttention = series.developmentProvider ||
        series.freshness != CandleFreshness.fresh;
    final color = needsAttention ? AppColors.caution : AppColors.brandTealBright;
    final title = series.developmentProvider
        ? 'DEVELOPMENT CANDLES'
        : series.freshness == CandleFreshness.stale
            ? 'STALE CANDLE RANGE'
            : 'VERIFIED OHLC · ${series.interval?.toUpperCase() ?? ''}';
    final providerDetail = series.message ??
        (series.fetchedAt == null
            ? 'Provider ${series.provider}'
            : 'Provider ${series.provider} · updated ${formatRelativeAge(series.fetchedAt!)}');
    final timestampDetail = series.lastPriceAt == null
        ? ''
        : ' · quote ${formatLocalTimestamp(series.lastPriceAt!)}';
    final detail = '$providerDetail · ${series.reconciliationReason}'
        '$timestampDetail';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            needsAttention ? Icons.science_outlined : Icons.verified_outlined,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(detail, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupDiagramFallback extends StatelessWidget {
  const _SetupDiagramFallback({
    required this.detail,
    required this.observedPrices,
    required this.hasCurrentSnapshot,
    required this.height,
    required this.title,
    required this.message,
    required this.icon,
  });

  final SignalDetail detail;
  final List<String> observedPrices;
  final bool hasCurrentSnapshot;
  final double height;
  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.caution.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppColors.caution.withValues(alpha: 0.42)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.caution, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: const TextStyle(color: AppColors.caution, fontSize: 10, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 2),
                    Text(message, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SetupChart(
          signal: detail.summary,
          targets: detail.targets,
          currentPrice: detail.currentPrice,
          observedPrices: observedPrices,
          priceMarkerLabel: hasCurrentSnapshot ? 'NOW' : 'LAST',
          height: height,
        ),
      ],
    );
  }
}

class _SetupMetrics extends StatelessWidget {
  const _SetupMetrics({
    required this.riskReward,
    required this.potentialGain,
    required this.potentialLoss,
  });

  final double riskReward;
  final double potentialGain;
  final double potentialLoss;

  @override
  Widget build(BuildContext context) {
    final items = [
      LabelValue(
        label: 'Risk / reward',
        value: '1 : ${riskReward.toStringAsFixed(2)}',
        icon: Icons.balance_rounded,
      ),
      LabelValue(
        label: 'Potential gain',
        value: '+${potentialGain.toStringAsFixed(2)}%',
        valueColor: AppColors.positive,
        icon: Icons.arrow_upward_rounded,
      ),
      LabelValue(
        label: 'Potential loss',
        value: '−${potentialLoss.toStringAsFixed(2)}%',
        valueColor: AppColors.negative,
        icon: Icons.arrow_downward_rounded,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = MediaQuery.textScalerOf(context).scale(1) > 1.25 ||
            constraints.maxWidth < 320;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < items.length; index++) ...[
                items[index],
                if (index != items.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < items.length; index++) ...[
              Expanded(child: items[index]),
              if (index != items.length - 1) const SizedBox(width: 8),
            ],
          ],
        );
      },
    );
  }
}

class _SignalHero extends StatelessWidget {
  const _SignalHero({required this.detail, required this.hasCurrentSnapshot});
  final SignalDetail detail;
  final bool hasCurrentSnapshot;

  @override
  Widget build(BuildContext context) {
    final signal = detail.summary;
    final isLong = signal.direction == SignalDirection.long;
    final statusTone = switch (signal.status) {
      SignalStatus.targetHit => BadgeTone.positive,
      SignalStatus.stopHit => BadgeTone.negative,
      SignalStatus.expired ||
      SignalStatus.cancelled ||
      SignalStatus.ambiguous => BadgeTone.caution,
      _ => BadgeTone.brand,
    };
    return AppCard(
      semanticLabel:
          '${signal.instrument.pairLabel}, ${signal.direction.label}, ${signal.status.label}, '
          '${hasCurrentSnapshot ? 'current price' : 'last recorded price'} ${detail.currentPrice} '
          'at ${formatLocalTimestamp(detail.priceUpdatedAt)}',
      gradient: AppGradients.surfaceGlow,
      borderColor: AppColors.brandMagenta.withValues(alpha: 0.32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CoinAvatar(symbol: signal.instrument.symbol, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(signal.instrument.pairLabel, style: Theme.of(context).textTheme.displaySmall),
                    const SizedBox(height: 3),
                    Text(
                      '${signal.instrument.exchange.toUpperCase()} · ${(signal.instrument.marketType?.label ?? 'Unclassified').toUpperCase()} · ${signal.timeframe}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hasCurrentSnapshot ? 'CURRENT PRICE' : 'LAST RECORDED',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail.currentPrice,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    formatLocalTimestamp(detail.priceUpdatedAt),
                    maxLines: 2,
                    textAlign: TextAlign.end,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 8.5),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              StatusBadge(
                label: signal.direction.label,
                icon: isLong ? Icons.north_east_rounded : Icons.south_east_rounded,
                tone: isLong ? BadgeTone.brand : BadgeTone.magenta,
              ),
              StatusBadge(
                label: signal.status.label,
                icon: Icons.radar_rounded,
                tone: statusTone,
              ),
              StatusBadge(
                label: '${signal.riskLevel.label} risk',
                icon: Icons.shield_outlined,
                tone: BadgeTone.caution,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PublishedSnapshot extends StatelessWidget {
  const _PublishedSnapshot({required this.detail});
  final SignalDetail detail;

  @override
  Widget build(BuildContext context) {
    final summary = detail.summary;
    return AppCard(
      semanticLabel:
          'Original published setup snapshot, entry ${detail.originalEntryMin} to ${detail.originalEntryMax}, '
          'stop ${detail.originalStopLoss}, timeframe ${summary.timeframe}',
      child: Column(
        children: [
          MetricRow(label: 'Published', value: formatLocalTimestamp(summary.publishedAt)),
          const SizedBox(height: 10),
          MetricRow(
            label: 'Exchange / market',
            value:
                '${summary.instrument.exchange} · ${summary.instrument.marketType?.label ?? 'Unclassified'}',
          ),
          const SizedBox(height: 10),
          MetricRow(
            label: 'Original entry zone',
            value: '${detail.originalEntryMin} – ${detail.originalEntryMax}',
          ),
          const SizedBox(height: 10),
          MetricRow(label: 'Original stop loss', value: detail.originalStopLoss),
          const SizedBox(height: 10),
          MetricRow(label: 'Timeframe', value: summary.timeframe),
          const SizedBox(height: 10),
          MetricRow(label: 'Expires', value: formatLocalTimestamp(summary.expiresAt)),
        ],
      ),
    );
  }
}

class _TargetsCard extends StatelessWidget {
  const _TargetsCard({required this.targets});
  final List<SignalTarget> targets;

  @override
  Widget build(BuildContext context) {
    if (targets.isEmpty) {
      return const AppCard(
        semanticLabel: 'No targets were published for this setup',
        child: Text('No targets were published for this setup.'),
      );
    }
    return AppCard(
      semanticLabel: '${targets.length} published targets',
      child: Column(
        children: [
          for (var index = 0; index < targets.length; index++) ...[
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.positive.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'TP${targets[index].sequence}',
                    style: const TextStyle(color: AppColors.positive, fontSize: 10, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(targets[index].price, style: Theme.of(context).textTheme.titleMedium),
                ),
                if (targets[index].hitAt != null)
                  const StatusBadge(
                    label: 'Hit',
                    icon: Icons.check_rounded,
                    tone: BadgeTone.positive,
                  )
                else
                  const Text('PENDING', style: TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w800)),
              ],
            ),
            if (index != targets.length - 1) const Divider(height: 24),
          ],
        ],
      ),
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({required this.event, required this.isLast});
  final SignalEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = switch (event.type) {
      SignalEventType.targetHit => AppColors.positive,
      SignalEventType.stopHit => AppColors.negative,
      SignalEventType.expired || SignalEventType.cancelled || SignalEventType.ambiguous => AppColors.caution,
      SignalEventType.correction || SignalEventType.manualOverride => AppColors.brandMagentaBright,
      _ => AppColors.brandTealBright,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: Column(
            children: [
              Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                  border: Border.all(color: color, width: 3),
                ),
              ),
              if (!isLast) Container(width: 1, height: 72, color: AppColors.borderStrong),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.type.label, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(formatLocalTimestamp(event.occurredAt), style: Theme.of(context).textTheme.bodySmall),
                if (event.marketPrice != null) ...[
                  const SizedBox(height: 5),
                  Text('Market price · ${event.marketPrice}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
                if (event.reason != null) ...[
                  const SizedBox(height: 5),
                  Text(event.reason!, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RevisionCard extends StatelessWidget {
  const _RevisionCard({required this.revision});
  final SignalRevision revision;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      semanticLabel:
          'Revision ${revision.revisionNumber}, ${revision.reason}, '
          'published ${formatLocalTimestamp(revision.publishedAt)}',
      borderColor: AppColors.brandMagenta.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(
            label: 'Revision ${revision.revisionNumber}',
            icon: Icons.history_rounded,
            tone: BadgeTone.magenta,
          ),
          const SizedBox(height: 10),
          for (final field in revision.changedFields.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: MetricRow(label: field.key.replaceAll('_', ' '), value: field.value),
            ),
          Text(revision.reason),
          const SizedBox(height: 7),
          Text(formatLocalTimestamp(revision.publishedAt), style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
