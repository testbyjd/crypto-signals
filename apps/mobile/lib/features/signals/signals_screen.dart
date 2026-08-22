import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/signal_widgets.dart';
import '../../data/fixtures/fixture_data.dart';
import '../../data/models/enums.dart';
import '../../data/models/models.dart';

class SignalsScreen extends ConsumerStatefulWidget {
  const SignalsScreen({super.key});

  @override
  ConsumerState<SignalsScreen> createState() => _SignalsScreenState();
}

class _SignalsScreenState extends ConsumerState<SignalsScreen> {
  FeedFilterStatus _status = FeedFilterStatus.active;
  MarketType? _marketType;
  SignalDirection? _direction;
  RiskLevel? _risk;
  String _search = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scenario = ref.watch(fixtureScenarioProvider);
    final filters = SignalFeedFilters(
      status: _status,
      marketType: _marketType,
      direction: _direction,
      risk: _risk,
      search: _search,
    );
    final signalsAsync = ref.watch(signalsFeedProvider(filters));

    return Scaffold(
      appBar: AppBar(title: const Text('Signals')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search pair (e.g. BTC)',
              ),
              onChanged: (value) => setState(() => _search = value.trim()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                FilterChip(
                  label: Text(_statusLabel(_status)),
                  selected: true,
                  onSelected: (_) {},
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(_marketType?.label ?? 'All markets'),
                  selected: _marketType != null,
                  onSelected: (_) => setState(
                    () => _marketType =
                        _marketType == null ? MarketType.spot : null,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(_direction?.label ?? 'All directions'),
                  selected: _direction != null,
                  onSelected: (_) => setState(
                    () => _direction =
                        _direction == null ? SignalDirection.long : null,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(_risk?.label ?? 'All risk'),
                  selected: _risk != null,
                  onSelected: (_) => setState(
                    () => _risk = _risk == null ? RiskLevel.medium : null,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Active'),
                  selected: _status == FeedFilterStatus.active,
                  onSelected: (_) =>
                      setState(() => _status = FeedFilterStatus.active),
                ),
                FilterChip(
                  label: const Text('Closed'),
                  selected: _status == FeedFilterStatus.closed,
                  onSelected: (_) =>
                      setState(() => _status = FeedFilterStatus.closed),
                ),
                FilterChip(
                  label: const Text('All'),
                  selected: _status == FeedFilterStatus.all,
                  onSelected: (_) =>
                      setState(() => _status = FeedFilterStatus.all),
                ),
              ],
            ),
          ),
          Expanded(
            child: signalsAsync.when(
              loading: () => const LoadingSkeleton(lines: 5),
              error: (error, _) => ErrorStateView(
                message: error.toString(),
                onRetry: () => ref.invalidate(signalsFeedProvider),
              ),
              data: (signals) {
                if (signals.isEmpty) {
                  return EmptyStateView(
                    title: 'No signals match these filters',
                    message: scenario == FixtureScenario.emptyActive
                        ? 'Try switching the fixture scenario in Settings to Normal data.'
                        : 'Adjust filters or search to see more setups.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: signals.length,
                  itemBuilder: (context, index) {
                    final signal = signals[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SignalCard(
                        signal: signal,
                        onTap: () => context.go('/signals/${signal.slug}'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(FeedFilterStatus status) => switch (status) {
        FeedFilterStatus.active => 'Active',
        FeedFilterStatus.closed => 'Closed',
        FeedFilterStatus.all => 'All',
      };
}

class SignalFeedFilters {
  const SignalFeedFilters({
    required this.status,
    this.marketType,
    this.direction,
    this.risk,
    this.search = '',
  });

  final FeedFilterStatus status;
  final MarketType? marketType;
  final SignalDirection? direction;
  final RiskLevel? risk;
  final String search;

  @override
  bool operator ==(Object other) {
    return other is SignalFeedFilters &&
        other.status == status &&
        other.marketType == marketType &&
        other.direction == direction &&
        other.risk == risk &&
        other.search == search;
  }

  @override
  int get hashCode => Object.hash(status, marketType, direction, risk, search);
}

final signalsFeedProvider =
    FutureProvider.family<List<SignalSummary>, SignalFeedFilters>((ref, filters) async {
  final scenario = ref.watch(fixtureScenarioProvider);
  if (scenario == FixtureScenario.loading) {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
  if (scenario == FixtureScenario.error) {
    throw Exception('Unable to load signals.');
  }
  return filterSignals(
    status: filters.status,
    marketType: filters.marketType,
    direction: filters.direction,
    risk: filters.risk,
    search: filters.search,
  );
});
