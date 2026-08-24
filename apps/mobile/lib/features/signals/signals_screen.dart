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
  bool _searchExpanded = false;
  final _searchController = TextEditingController();

  Future<void> _openFilters() async {
    var marketType = _marketType;
    var direction = _direction;
    var risk = _risk;
    final selection = await showModalBottomSheet<_SignalFilterSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FILTER SIGNALS',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                _FilterSheetSection<MarketType>(
                  title: 'Market',
                  selected: marketType,
                  options: MarketType.values,
                  label: (value) => value.label,
                  onSelected: (value) =>
                      setSheetState(() => marketType = value),
                ),
                const SizedBox(height: 16),
                _FilterSheetSection<SignalDirection>(
                  title: 'Direction',
                  selected: direction,
                  options: SignalDirection.values,
                  label: (value) => value.label,
                  onSelected: (value) => setSheetState(() => direction = value),
                ),
                const SizedBox(height: 16),
                _FilterSheetSection<RiskLevel>(
                  title: 'Risk',
                  selected: risk,
                  options: RiskLevel.values,
                  label: (value) => value.label,
                  onSelected: (value) => setSheetState(() => risk = value),
                ),
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => setSheetState(() {
                        marketType = null;
                        direction = null;
                        risk = null;
                      }),
                      child: const Text('Clear all'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(
                        context,
                        _SignalFilterSelection(
                          marketType: marketType,
                          direction: direction,
                          risk: risk,
                        ),
                      ),
                      child: const Text('Apply filters'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selection != null && mounted) {
      setState(() {
        _marketType = selection.marketType;
        _direction = selection.direction;
        _risk = selection.risk;
      });
    }
  }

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
          freshnessAsync.when(
            data: (home) => FreshnessBadge(
              health: home.serviceHealth,
              developmentData: home.marketData.developmentData,
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) =>
                const FreshnessBadge(health: ServiceHealth.offline),
          ),
          IconButton(
            tooltip: _searchExpanded ? 'Close search' : 'Search signals',
            onPressed: () {
              setState(() {
                _searchExpanded = !_searchExpanded;
                if (!_searchExpanded) {
                  _searchController.clear();
                  _search = '';
                }
              });
            },
            icon: Icon(
              _searchExpanded ? Icons.close_rounded : Icons.search_rounded,
            ),
          ),
          const AppSettingsAction(),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          if (_searchExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 7, 18, 0),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.brandTealBright,
                  ),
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
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
            child: Row(
              children: [
                OutlinedButton.icon(
                  key: const Key('signals-filters-button'),
                  onPressed: _openFilters,
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(
                    _activeFilterCount == 0
                        ? 'Filters'
                        : 'Filters ($_activeFilterCount)',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${_statusLabel(_status)} · newest first',
                    maxLines: 2,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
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
                  onRefresh: () async =>
                      ref.invalidate(signalsFeedProvider(filters)),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 2, 18, 26),
                    itemCount: signals.length + 1,
                    itemBuilder: (context, index) {
                      if (index == signals.length) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: ApiCompactFinancialDisclaimerNotice(),
                        );
                      }
                      final signal = signals[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: SignalCard(
                          key: index == 0
                              ? const Key('signals-first-card')
                              : null,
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

  int get _activeFilterCount =>
      [_marketType, _direction, _risk].where((value) => value != null).length;
}

class _StatusTab extends StatelessWidget {
  const _StatusTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });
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

class _SignalFilterSelection {
  const _SignalFilterSelection({
    required this.marketType,
    required this.direction,
    required this.risk,
  });

  final MarketType? marketType;
  final SignalDirection? direction;
  final RiskLevel? risk;
}

class _FilterSheetSection<T> extends StatelessWidget {
  const _FilterSheetSection({
    required this.title,
    required this.selected,
    required this.options,
    required this.label,
    required this.onSelected,
  });

  final String title;
  final T? selected;
  final List<T> options;
  final String Function(T value) label;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: selected == null,
              onSelected: (_) => onSelected(null),
            ),
            for (final option in options)
              ChoiceChip(
                label: Text(label(option)),
                selected: selected == option,
                onSelected: (_) => onSelected(option),
              ),
          ],
        ),
      ],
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
