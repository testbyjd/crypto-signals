import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/financial_disclaimer_notice.dart';
import '../../core/widgets/signal_widgets.dart';
import '../../data/models/enums.dart';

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
    final freshnessAsync = ref.watch(homeDataProvider);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('SIGNALS'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Center(
              child: SizedBox(
                width: 92,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: freshnessAsync.when(
                    data: (home) => FreshnessBadge(
                      health: home.serviceHealth,
                      developmentData: home.marketData.developmentData,
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const FreshnessBadge(
                      health: ServiceHealth.offline,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 7, 18, 0),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.brandTealBright),
                hintText: 'Search pair (e.g. BTC)',
                suffixIcon: _search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _search = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
              onChanged: (value) => setState(() => _search = value.trim()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  for (final status in FeedFilterStatus.values)
                    Expanded(
                      child: _StatusTab(
                        label: _statusLabel(status),
                        selected: _status == status,
                        onTap: () => setState(() => _status = status),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 61,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              children: [
                _FilterMenu<MarketType>(
                  label: _marketType?.label ?? 'All markets',
                  value: _marketType,
                  values: MarketType.values,
                  itemLabel: (value) => value.label,
                  onChanged: (value) => setState(() => _marketType = value),
                ),
                const SizedBox(width: 8),
                _FilterMenu<SignalDirection>(
                  label: _direction?.label ?? 'All directions',
                  value: _direction,
                  values: SignalDirection.values,
                  itemLabel: (value) => value.label,
                  onChanged: (value) => setState(() => _direction = value),
                ),
                const SizedBox(width: 8),
                _FilterMenu<RiskLevel>(
                  label: _risk == null ? 'All risk' : '${_risk!.label} risk',
                  value: _risk,
                  values: RiskLevel.values,
                  itemLabel: (value) => '${value.label} risk',
                  onChanged: (value) => setState(() => _risk = value),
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
                    icon: Icons.filter_alt_off_outlined,
                  );
                }
                return RefreshIndicator(
                  color: AppColors.brandPrimary,
                  onRefresh: () async => ref.invalidate(signalsFeedProvider(filters)),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 3, 18, 26),
                    itemCount: signals.length + 2,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: ApiFinancialDisclaimerNotice(),
                        );
                      }
                      if (index == 1) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Text(
                                '${signals.length} ${_statusLabel(_status).toLowerCase()} setups',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const Spacer(),
                              const Text(
                                'NEWEST FIRST',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      final signal = signals[index - 2];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: SignalCard(
                          signal: signal,
                          onTap: () => context.go('/signals/${signal.slug}'),
                        ),
                      );
                    },
                  ),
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

class _StatusTab extends StatelessWidget {
  const _StatusTab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 39,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected ? AppGradients.brand : null,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              color: selected ? AppColors.background : AppColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.75,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.label,
    required this.value,
    required this.values,
    required this.itemLabel,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<T> values;
  final String Function(T value) itemLabel;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T?>(
      initialValue: value,
      color: AppColors.surfaceElevated,
      onSelected: onChanged,
      itemBuilder: (context) => [
        PopupMenuItem<T?>(value: null, child: const Text('All')),
        for (final option in values)
          PopupMenuItem<T?>(value: option, child: Text(itemLabel(option))),
      ],
      child: Container(
        height: 39,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: value == null
              ? AppColors.surface
              : AppColors.brandPrimary.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value == null ? AppColors.border : AppColors.brandPrimary.withValues(alpha: 0.42),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: value == null ? AppColors.textSecondary : AppColors.brandTealBright,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 7),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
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
