import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/metric_charts.dart';
import '../../data/fixtures/fixture_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  Future<void> _openAddSheet() async {
    final query = ValueNotifier<String>('');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ADD A MARKET', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text('Track supported crypto pairs locally on this device.', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 14),
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search symbol',
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.brandTealBright),
                  ),
                  onChanged: (value) => query.value = value,
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<String>(
                  valueListenable: query,
                  builder: (context, search, _) {
                    final results = fixtureSearchableInstruments.where((item) {
                      if (search.isEmpty) return true;
                      final normalized = search.toLowerCase();
                      return item.symbol.toLowerCase().contains(normalized) ||
                          item.pairLabel.toLowerCase().contains(normalized);
                    });
                    return SizedBox(
                      height: 260,
                      child: ListView(
                        children: results.map((instrument) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CoinAvatar(symbol: instrument.symbol, size: 38),
                            title: Text(instrument.pairLabel),
                            subtitle: Text(
                              '${instrument.exchange} · ${instrument.marketType?.label ?? 'Unclassified'}',
                            ),
                            trailing: const Icon(Icons.add_circle_outline, color: AppColors.brandTealBright),
                            onTap: () {
                              ref.read(watchlistItemsStateProvider.notifier).addInstrument(instrument);
                              Navigator.pop(context);
                            },
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
    query.dispose();
  }

  Future<void> _openAlertSheet(WatchlistItem item) async {
    var enabled = item.alertEnabled;
    final controller = TextEditingController(text: item.alertPrice ?? '');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  0,
                  18,
                  MediaQuery.viewInsetsOf(context).bottom + 18,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CoinAvatar(symbol: item.symbol, size: 42),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('PRICE ALERT', style: Theme.of(context).textTheme.headlineSmall),
                              Text(item.pairLabel, style: Theme.of(context).textTheme.bodyMedium),
                            ],
                          ),
                        ),
                        Switch(value: enabled, onChanged: (value) => setSheetState(() => enabled = value)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller,
                      enabled: enabled,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Alert price',
                        hintText: 'e.g. 64000.00',
                        prefixIcon: Icon(Icons.notifications_active_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.phone_android_rounded, size: 16, color: AppColors.textMuted),
                        SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'This alert is stored on this device only.',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          ref.read(watchlistItemsStateProvider.notifier).updateAlert(
                                item.symbol,
                                alertEnabled: enabled,
                                alertPrice: controller.text.trim(),
                              );
                          Navigator.pop(context);
                        },
                        child: const Text('Save alert'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scenario = ref.watch(fixtureScenarioProvider);
    final itemsAsync = ref.watch(watchlistMarketItemsProvider);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('WATCHLIST'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: SizedBox(
              width: 132,
              child: FilledButton.icon(
                onPressed: _openAddSheet,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('ADD PAIR'),
                ),
              ),
            ),
          ),
        ],
      ),
      body: itemsAsync.when(
        loading: () => const LoadingSkeleton(lines: 5),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(watchlistMarketItemsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyStateView(
              title: 'Your watchlist is empty',
              message: 'Add pairs to track prices locally on this device.',
              icon: Icons.star_outline,
            );
          }
          final showStatus = scenario == FixtureScenario.offline ||
              scenario == FixtureScenario.stale;
          return RefreshIndicator(
            color: AppColors.brandPrimary,
            onRefresh: () async => ref.invalidate(watchlistMarketItemsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 28),
              itemCount: items.length + (showStatus ? 1 : 0),
              itemBuilder: (context, index) {
                if (showStatus && index == 0) {
                  return ServiceStatusBanner(
                    health: scenario == FixtureScenario.offline
                        ? ServiceHealth.offline
                        : ServiceHealth.stale,
                    message: scenario == FixtureScenario.offline
                        ? 'Showing locally stored watchlist prices while offline.'
                        : 'Watchlist prices are stale.',
                  );
                }
                final itemIndex = index - (showStatus ? 1 : 0);
                final item = items[itemIndex];
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    itemIndex == 0 ? 10 : 0,
                    18,
                    11,
                  ),
                  child: _MarketCard(
                    item: item,
                    onConfigureAlert: () => _openAlertSheet(item),
                    onRemove: () => ref
                        .read(watchlistItemsStateProvider.notifier)
                        .remove(item.symbol),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _MarketCard extends StatelessWidget {
  const _MarketCard({required this.item, required this.onConfigureAlert, required this.onRemove});
  final WatchlistItem item;
  final VoidCallback onConfigureAlert;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final movement = double.tryParse(item.changePercent24h.trim().replaceFirst('+', '')) ?? 0;
    final positive = movement > 0;
    final negative = movement < 0;
    final color = positive
        ? AppColors.positive
        : negative
            ? AppColors.negative
            : AppColors.textSecondary;
    final movementLabel = movement == 0 ? item.changePercent24h : signedChangeLabel(item.changePercent24h);
    return AppCard(
      semanticLabel:
          '${item.pairLabel}, current price ${item.price}, 24 hour change $movementLabel percent, '
          '24 hour volume ${formatCompactVolume(item.volume24h)}, '
          'price alert ${item.alertEnabled ? 'on' : 'off'}',
      gradient: AppGradients.surfaceGlow,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CoinAvatar(symbol: item.symbol, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.pairLabel, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text('Updated ${formatRelativeAge(item.updatedAt)}', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Market actions',
                color: AppColors.surfaceElevated,
                onSelected: (value) {
                  if (value == 'remove') onRemove();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'remove', child: Text('Remove from watchlist')),
                ],
                icon: const Icon(Icons.more_horiz_rounded, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CURRENT PRICE', style: TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                    const SizedBox(height: 4),
                    Text(item.price, style: const TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          positive
                              ? Icons.arrow_upward_rounded
                              : negative
                                  ? Icons.arrow_downward_rounded
                                  : Icons.horizontal_rule_rounded,
                          color: color,
                          size: 15,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '$movementLabel% 24H',
                              style: TextStyle(
                                color: color,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // The sparkline is supporting detail; the signed number and arrow
              // carry the meaning. Let it give up width at large text sizes
              // rather than push the price column off the card.
              Flexible(
                child: ChangeTrend(
                  change: item.changePercent24h,
                  symbol: item.pairLabel,
                  width: 125,
                  height: 52,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.backgroundRaised,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Expanded(
                  child: LabelValue(
                    label: '24h volume',
                    value: formatCompactVolume(item.volume24h),
                    icon: Icons.bar_chart_rounded,
                  ),
                ),
                Container(width: 1, height: 30, color: AppColors.border),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PRICE ALERT', style: TextStyle(color: AppColors.textMuted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            item.alertEnabled ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                            color: item.alertEnabled ? AppColors.brandTealBright : AppColors.textMuted,
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              item.alertEnabled ? 'ON · ${item.alertPrice ?? 'Set price'}' : 'OFF',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: item.alertEnabled ? AppColors.brandTealBright : AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onConfigureAlert,
                  tooltip: 'Configure local price alert',
                  icon: const Icon(Icons.tune_rounded, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
