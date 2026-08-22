import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/setup_chart.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

class SignalDetailScreen extends ConsumerWidget {
  const SignalDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(signalDetailProvider(slug));
    final legalAsync = ref.watch(legalContentProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Signal detail'),
        actions: [
          IconButton(
            tooltip: 'Copy signal link',
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: 'cryptosignals://app/signals/$slug'),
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
          onRetry: () => ref.invalidate(signalDetailProvider(slug)),
        ),
        data: (detail) {
          if (detail == null) {
            return const EmptyStateView(
              title: 'Signal not found',
              message: 'This setup is not available right now.',
              icon: Icons.manage_search_rounded,
            );
          }

          final summary = detail.summary;
          final legal = legalAsync.asData?.value;
          final riskReward = setupRiskReward(summary, detail.targets);
          final tp1 = detail.targets.isEmpty ? summary.nearestTarget : detail.targets.first.price;
          final potentialGain = setupPotentialPercent(signal: summary, price: tp1);
          final potentialLoss = setupPotentialPercent(signal: summary, price: summary.stopLoss);
          final observedPrices = detail.events
              .map((event) => event.marketPrice)
              .whereType<String>()
              .toList();
          final latestEventAt = detail.events.isEmpty
              ? null
              : detail.events
                  .map((event) => event.occurredAt)
                  .reduce((latest, value) => value.isAfter(latest) ? value : latest);
          final hasCurrentSnapshot = latestEventAt == null || detail.priceUpdatedAt.isAfter(latestEventAt);

          return RefreshIndicator(
            color: AppColors.brandPrimary,
            onRefresh: () async => ref.invalidate(signalDetailProvider(slug)),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
              children: [
                _SignalHero(detail: detail, hasCurrentSnapshot: hasCurrentSnapshot),
                const SectionHeader(title: 'Setup levels'),
                AppCard(
                  semanticLabel:
                      'Setup levels for ${summary.instrument.pairLabel}, risk reward ${riskReward.toStringAsFixed(2)}, '
                      'potential gain ${potentialGain.toStringAsFixed(2)} percent, '
                      'potential loss ${potentialLoss.toStringAsFixed(2)} percent',
                  padding: const EdgeInsets.all(12),
                  borderColor: AppColors.brandPrimary.withValues(alpha: 0.34),
                  gradient: AppGradients.surfaceGlow,
                  child: Column(
                    children: [
                      SetupChart(
                        signal: summary,
                        targets: detail.targets,
                        currentPrice: detail.currentPrice,
                        observedPrices: observedPrices,
                        priceMarkerLabel: hasCurrentSnapshot ? 'NOW' : 'LAST',
                        // A hard 306 overflowed the card on shorter viewports.
                        height: MediaQuery.sizeOf(context).height < 820 ? 236 : 306,
                      ),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          Expanded(
                            child: LabelValue(
                              label: 'Risk / reward',
                              value: '1 : ${riskReward.toStringAsFixed(2)}',
                              icon: Icons.balance_rounded,
                            ),
                          ),
                          Expanded(
                            child: LabelValue(
                              label: 'Potential gain',
                              value: '+${potentialGain.toStringAsFixed(2)}%',
                              valueColor: AppColors.positive,
                              icon: Icons.arrow_upward_rounded,
                            ),
                          ),
                          Expanded(
                            child: LabelValue(
                              label: 'Potential loss',
                              value: '−${potentialLoss.toStringAsFixed(2)}%',
                              valueColor: AppColors.negative,
                              icon: Icons.arrow_downward_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SetupProgress(signal: summary),
                    ],
                  ),
                ),
                const SectionHeader(title: 'Published setup'),
                _PublishedSnapshot(detail: detail),
                const SectionHeader(title: 'Targets'),
                _TargetsCard(targets: detail.targets),
                const SectionHeader(title: 'Rationale'),
                AppCard(
                  semanticLabel: 'Published rationale, ${detail.rationale}',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.format_quote_rounded, color: AppColors.brandMagentaBright),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          detail.rationale,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionHeader(title: 'Lifecycle timeline'),
                AppCard(
                  semanticLabel:
                      'Lifecycle timeline with ${detail.events.length} events',
                  child: Column(
                    children: [
                      for (var index = 0; index < detail.events.length; index++)
                        _TimelineEvent(
                          event: detail.events[index],
                          isLast: index == detail.events.length - 1,
                        ),
                    ],
                  ),
                ),
                if (detail.revisions.isNotEmpty) ...[
                  const SectionHeader(title: 'Published revisions'),
                  ...detail.revisions.map(
                    (revision) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _RevisionCard(revision: revision),
                    ),
                  ),
                ],
                const SectionHeader(title: 'Transparency'),
                AppCard(
                  semanticLabel:
                      'Transparency, methodology version ${detail.methodologyVersion}',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.lock_clock_outlined, color: AppColors.brandTealBright, size: 19),
                          const SizedBox(width: 9),
                          Text('Methodology v${detail.methodologyVersion}', style: Theme.of(context).textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Published values are timestamped before the outcome. Current price and later lifecycle events are displayed separately.',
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
                ),
              ],
            ),
          );
        },
      ),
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
    return AppCard(
      semanticLabel:
          '${signal.instrument.pairLabel}, ${signal.direction.label}, ${signal.status.label}, '
          '${hasCurrentSnapshot ? 'current price' : 'last recorded price'} ${detail.currentPrice}',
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
                      '${signal.instrument.exchange.toUpperCase()} · ${signal.instrument.marketType.label.toUpperCase()} · ${signal.timeframe}',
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
                    formatRelativeAge(detail.priceUpdatedAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 9),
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
              StatusBadge(label: signal.status.label, icon: Icons.radar_rounded, tone: BadgeTone.brand),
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
          'Published setup snapshot, immutable ID ${summary.id}, entry ${summary.entryZoneLabel}, '
          'stop ${summary.stopLoss}, timeframe ${summary.timeframe}',
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.brandPrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined, color: AppColors.brandTealBright, size: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Immutable public ID · ${summary.id}',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          MetricRow(label: 'Published', value: formatLocalTimestamp(summary.publishedAt)),
          const SizedBox(height: 10),
          MetricRow(label: 'Exchange / market', value: '${summary.instrument.exchange} · ${summary.instrument.marketType.label}'),
          const SizedBox(height: 10),
          MetricRow(label: 'Entry zone', value: summary.entryZoneLabel),
          const SizedBox(height: 10),
          MetricRow(label: 'Stop loss', value: summary.stopLoss),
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
