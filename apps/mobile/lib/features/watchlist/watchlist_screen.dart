import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/metric_charts.dart';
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
                Text(
                  'ADD A MARKET',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'Track supported crypto pairs locally on this device.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search symbol',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: AppColors.brandTealBright,
                    ),
                  ),
                  onChanged: (value) => query.value = value,
                ),
                const SizedBox(height: 12),
                Consumer(
                  builder: (context, sheetRef, _) {
                    final instrumentsAsync = sheetRef.watch(
                      supportedInstrumentsProvider,
                    );
                    return ValueListenableBuilder<String>(
                      valueListenable: query,
                      builder: (context, search, _) => SizedBox(
                        height: 260,
                        child: instrumentsAsync.when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (error, _) => Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Supported markets are unavailable.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () => sheetRef.invalidate(
                                    supportedInstrumentsProvider,
                                  ),
                                  child: const Text('Try again'),
                                ),
                              ],
                            ),
                          ),
                          data: (instruments) {
                            final normalized = search.trim().toLowerCase();
                            final results = instruments
                                .where((item) {
                                  if (normalized.isEmpty) return true;
                                  return item.symbol.toLowerCase().contains(
                                        normalized,
                                      ) ||
                                      item.pairLabel.toLowerCase().contains(
                                        normalized,
                                      );
                                })
                                .toList(growable: false);
                            if (results.isEmpty) {
                              return const Center(
                                child: Text('No supported markets found.'),
                              );
                            }
                            return ListView.builder(
                              itemCount: results.length,
                              itemBuilder: (context, index) {
                                final instrument = results[index];
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CoinAvatar(
                                    symbol: instrument.symbol,
                                    size: 38,
                                  ),
                                  title: Text(instrument.pairLabel),
                                  subtitle: Text(
                                    '${instrument.exchange} · '
                                    '${instrument.marketType?.label ?? 'Unclassified'}',
                                  ),
                                  trailing: const Icon(
                                    Icons.add_circle_outline,
                                    color: AppColors.brandTealBright,
                                  ),
                                  onTap: () {
                                    sheetRef
                                        .read(
                                          watchlistItemsStateProvider.notifier,
                                        )
                                        .addInstrument(instrument);
                                    Navigator.pop(context);
                                  },
                                );
                              },
                            );
                          },
                        ),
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
                              Text(
                                'PRICE ALERT',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              Text(
                                item.pairLabel,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: enabled,
                          onChanged: (value) =>
                              setSheetState(() => enabled = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller,
                      enabled: enabled,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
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
                        Icon(
                          Icons.phone_android_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'This alert is stored on this device only.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          ref
                              .read(watchlistItemsStateProvider.notifier)
                              .updateAlert(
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
          IconButton(
            onPressed: _openAddSheet,
            tooltip: 'Add pair',
            icon: const Icon(Icons.add_rounded),
          ),
          const AppSettingsAction(),
          const SizedBox(width: 6),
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
          final showStatus =
              scenario == FixtureScenario.offline ||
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
  const _MarketCard({
    required this.item,
    required this.onConfigureAlert,
    required this.onRemove,
  });
  final WatchlistItem item;
  final VoidCallback onConfigureAlert;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final movement =
        double.tryParse(item.changePercent24h.trim().replaceFirst('+', '')) ??
        0;
    final positive = movement > 0;
    final negative = movement < 0;
    final color = positive
        ? AppColors.positive
        : negative
        ? AppColors.negative
        : AppColors.textSecondary;
    final movementLabel = movement == 0
        ? item.changePercent24h
        : signedChangeLabel(item.changePercent24h);
    return AppCard(
      semanticLabel:
          '${item.pairLabel}, current price ${item.price}, 24 hour change $movementLabel percent, '
          'price alert ${item.alertEnabled ? 'on' : 'off'}, updated ${formatRelativeAge(item.updatedAt)}. '
          'Tap to configure the local price alert.',
      onTap: onConfigureAlert,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      child: Row(
        children: [
          CoinAvatar(symbol: item.symbol, size: 34),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.pairLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.price,
                    maxLines: 1,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 57,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(
                  positive
                      ? Icons.arrow_upward_rounded
                      : negative
                      ? Icons.arrow_downward_rounded
                      : Icons.horizontal_rule_rounded,
                  color: color,
                  size: 14,
                ),
                const SizedBox(width: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$movementLabel%',
                      maxLines: 1,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ChangeTrend(
            change: item.changePercent24h,
            symbol: item.pairLabel,
            width: 48,
            height: 28,
          ),
          SizedBox(
            width: 36,
            child: Tooltip(
              message: item.alertEnabled
                  ? 'Alert on at ${item.alertPrice ?? 'configured price'}'
                  : 'Alert off',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.alertEnabled
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: item.alertEnabled
                        ? AppColors.brandTealBright
                        : AppColors.textMuted,
                    size: 17,
                  ),
                  Text(
                    item.alertEnabled ? 'ON' : 'OFF',
                    style: TextStyle(
                      color: item.alertEnabled
                          ? AppColors.brandTealBright
                          : AppColors.textMuted,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: PopupMenuButton<String>(
              tooltip: 'Watchlist actions',
              color: AppColors.surfaceElevated,
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'alert') onConfigureAlert();
                if (value == 'remove') onRemove();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'alert', child: Text('Configure alert')),
                PopupMenuItem(
                  value: 'remove',
                  child: Text('Remove from watchlist'),
                ),
              ],
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.textMuted,
                size: 19,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
