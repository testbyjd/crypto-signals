import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../data/fixtures/fixture_data.dart';
import '../../data/models/enums.dart';

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  final _alertControllers = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final controller in _alertControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String symbol, String? initial) {
    return _alertControllers.putIfAbsent(
      symbol,
      () => TextEditingController(text: initial ?? ''),
    );
  }

  Future<void> _openAddSheet() async {
    final query = ValueNotifier<String>('');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add pair', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search symbol',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => query.value = value,
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<String>(
                valueListenable: query,
                builder: (context, search, _) {
                  final results = fixtureSearchableInstruments.where((item) {
                    if (search.isEmpty) return true;
                    final q = search.toLowerCase();
                    return item.symbol.toLowerCase().contains(q) ||
                        item.pairLabel.toLowerCase().contains(q);
                  });
                  return SizedBox(
                    height: 240,
                    child: ListView(
                      children: results.map((instrument) {
                        return ListTile(
                          title: Text(instrument.pairLabel),
                          subtitle: Text(
                            '${instrument.exchange} • ${instrument.marketType.label}',
                          ),
                          onTap: () {
                            ref
                                .read(watchlistItemsStateProvider.notifier)
                                .addInstrument(instrument);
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scenario = ref.watch(fixtureScenarioProvider);
    if (scenario == FixtureScenario.error) {
      return Scaffold(
        appBar: AppBar(title: const Text('Watchlist')),
        body: ErrorStateView(
          message: 'Unable to load watchlist.',
          onRetry: () => ref.invalidate(watchlistItemsProvider),
        ),
      );
    }
    if (scenario == FixtureScenario.loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Watchlist')),
        body: const LoadingSkeleton(lines: 4),
      );
    }

    final items = ref.watch(watchlistItemsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        actions: [
          IconButton(
            onPressed: _openAddSheet,
            icon: const Icon(Icons.add),
            tooltip: 'Add pair',
          ),
        ],
      ),
      body: items.isEmpty
          ? const EmptyStateView(
              title: 'Your watchlist is empty',
              message: 'Add pairs to track prices locally on this device.',
              icon: Icons.star_outline,
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.pairLabel,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              onPressed: () => ref
                                  .read(watchlistItemsStateProvider.notifier)
                                  .remove(item.symbol),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Remove from watchlist',
                            ),
                          ],
                        ),
                        Text(
                          '${item.price} • ${signedChangeLabel(item.changePercent24h)}% • Updated ${formatRelativeAge(item.updatedAt)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Local price alert'),
                          subtitle: const Text('Alerts are stored on this device only.'),
                          value: item.alertEnabled,
                          onChanged: (enabled) {
                            ref.read(watchlistItemsStateProvider.notifier).updateAlert(
                                  item.symbol,
                                  alertEnabled: enabled,
                                );
                          },
                        ),
                        TextField(
                          controller: _controllerFor(item.symbol, item.alertPrice),
                          decoration: const InputDecoration(
                            labelText: 'Alert price',
                            hintText: 'e.g. 64000.00',
                          ),
                          onSubmitted: (value) {
                            ref.read(watchlistItemsStateProvider.notifier).updateAlert(
                                  item.symbol,
                                  alertPrice: value,
                                  alertEnabled: item.alertEnabled,
                                );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
