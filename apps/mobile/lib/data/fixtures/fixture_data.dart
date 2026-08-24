import 'dart:math' as math;

import '../models/enums.dart';
import '../models/models.dart';

/// Fixed UTC reference time for deterministic fixtures and tests.
final DateTime fixtureReferenceTime = DateTime.utc(2026, 8, 22, 8, 5);

const String fixtureMarketProvider = 'mobile-fixture-development';

/// Debug/test marker only. Release disclaimer wording always comes from a
/// backend API response and is intentionally not duplicated in mobile code.
const String fixtureFinancialDisclaimer =
    'API-provided financial disclaimer fixture for surface tests.';

const MarketDataState fixtureMarketDataState = MarketDataState(
  provider: fixtureMarketProvider,
  source: 'fixture',
  mode: 'development',
  developmentData: true,
  freshness: ServiceHealth.healthy,
  asOf: null,
  message: 'Deterministic local fixtures are active; values are not production market data.',
);

Instrument _btcInstrument({MarketType type = MarketType.futures}) => Instrument(
      symbol: 'BTCUSDT',
      exchange: 'Binance',
      marketType: type,
      baseAsset: 'BTC',
      quoteAsset: 'USDT',
    );

Instrument _ethInstrument({MarketType type = MarketType.spot}) => Instrument(
      symbol: 'ETHUSDT',
      exchange: 'Binance',
      marketType: type,
      baseAsset: 'ETH',
      quoteAsset: 'USDT',
    );

Instrument _solInstrument() => const Instrument(
      symbol: 'SOLUSDT',
      exchange: 'Binance',
      marketType: MarketType.futures,
      baseAsset: 'SOL',
      quoteAsset: 'USDT',
    );

MarketSnapshot fixtureMarketSnapshotFor(
  Instrument instrument, {
  String timeframe = 'QUOTE',
  CandleFreshness freshness = CandleFreshness.fresh,
}) {
  final (price, asOf) = switch (instrument.symbol) {
    'BTCUSDT' => ('61500.00', DateTime.utc(2026, 8, 22, 8, 4)),
    'ETHUSDT' => ('3440.00', DateTime.utc(2026, 8, 22, 8, 3)),
    'SOLUSDT' => ('179.80', DateTime.utc(2026, 8, 22, 8, 2)),
    'LINKUSDT' => ('14.82', DateTime.utc(2026, 8, 22, 8, 1)),
    'AVAXUSDT' => ('35.20', DateTime.utc(2026, 8, 22, 8, 1)),
    _ => ('100.00', fixtureReferenceTime),
  };

  return MarketSnapshot(
    provider: fixtureMarketProvider,
    source: 'fixture',
    symbol: instrument.symbol,
    exchange: instrument.exchange,
    timeframe: timeframe.toUpperCase(),
    price: price,
    asOf: asOf,
    freshness: freshness,
    developmentData: true,
  );
}

final List<SignalSummary> fixtureSignalSummaries = [
  SignalSummary(
    id: '01J8BTC001',
    slug: 'btc-usdt-long-01j8btc001',
    instrument: _btcInstrument(),
    direction: SignalDirection.long,
    status: SignalStatus.entryTriggered,
    entryMin: '61200.00',
    entryMax: '61800.00',
    stopLoss: '59800.00',
    nearestTarget: '63200.00',
    riskLevel: RiskLevel.high,
    timeframe: '4H',
    publishedAt: DateTime.utc(2026, 8, 22, 4, 0),
    expiresAt: DateTime.utc(2026, 8, 24, 4, 0),
    progressPercent: 0.42,
  ),
  SignalSummary(
    id: '01J8ETH002',
    slug: 'eth-usdt-short-01j8eth002',
    instrument: _ethInstrument(),
    direction: SignalDirection.short,
    status: SignalStatus.published,
    entryMin: '3420.00',
    entryMax: '3460.00',
    stopLoss: '3525.00',
    nearestTarget: '3280.00',
    riskLevel: RiskLevel.medium,
    timeframe: '1H',
    publishedAt: DateTime.utc(2026, 8, 22, 6, 30),
    expiresAt: DateTime.utc(2026, 8, 23, 6, 30),
    progressPercent: 0.15,
  ),
  SignalSummary(
    id: '01J8SOL003',
    slug: 'sol-usdt-long-01j8sol003',
    instrument: _solInstrument(),
    direction: SignalDirection.long,
    status: SignalStatus.published,
    entryMin: '178.50',
    entryMax: '181.20',
    stopLoss: '172.00',
    nearestTarget: '188.00',
    riskLevel: RiskLevel.low,
    timeframe: '4H',
    publishedAt: DateTime.utc(2026, 8, 21, 20, 0),
    expiresAt: DateTime.utc(2026, 8, 23, 20, 0),
    progressPercent: 0.08,
  ),
  SignalSummary(
    id: '01J8BTC004',
    slug: 'btc-usdt-long-01j8btc004-closed',
    instrument: _btcInstrument(type: MarketType.spot),
    direction: SignalDirection.long,
    status: SignalStatus.targetHit,
    entryMin: '60500.00',
    entryMax: '60800.00',
    stopLoss: '59200.00',
    nearestTarget: '62500.00',
    riskLevel: RiskLevel.medium,
    timeframe: '4H',
    publishedAt: DateTime.utc(2026, 8, 18, 12, 0),
    expiresAt: DateTime.utc(2026, 8, 20, 12, 0),
    progressPercent: 1.0,
  ),
  SignalSummary(
    id: '01J8ETH005',
    slug: 'eth-usdt-long-01j8eth005-closed',
    instrument: _ethInstrument(type: MarketType.futures),
    direction: SignalDirection.long,
    status: SignalStatus.stopHit,
    entryMin: '3180.00',
    entryMax: '3220.00',
    stopLoss: '3100.00',
    nearestTarget: '3350.00',
    riskLevel: RiskLevel.high,
    timeframe: '1H',
    publishedAt: DateTime.utc(2026, 8, 17, 8, 0),
    expiresAt: DateTime.utc(2026, 8, 19, 8, 0),
    progressPercent: 0.0,
  ),
  SignalSummary(
    id: '01J8SOL006',
    slug: 'sol-usdt-short-01j8sol006-closed',
    instrument: _solInstrument(),
    direction: SignalDirection.short,
    status: SignalStatus.expired,
    entryMin: '195.00',
    entryMax: '198.00',
    stopLoss: '204.00',
    nearestTarget: '182.00',
    riskLevel: RiskLevel.medium,
    timeframe: '4H',
    publishedAt: DateTime.utc(2026, 8, 10, 16, 0),
    expiresAt: DateTime.utc(2026, 8, 12, 16, 0),
    progressPercent: 0.0,
  ),
];

final Map<String, SignalDetail> fixtureSignalDetails = {
  'btc-usdt-long-01j8btc001': SignalDetail(
    summary: fixtureSignalSummaries[0],
    targets: const [
      SignalTarget(sequence: 1, price: '63200.00'),
      SignalTarget(sequence: 2, price: '64800.00'),
    ],
    rationale:
        'Breakout retest with rising volume on the 4H chart. Invalid below the stated stop. '
        'Targets sized for partial profit-taking; move stop to breakeven only after TP1 confirmation.',
    events: [
      SignalEvent(
        id: 'evt-001',
        type: SignalEventType.published,
        occurredAt: DateTime.utc(2026, 8, 22, 4, 0),
        source: 'admin',
        marketPrice: '60950.00',
      ),
      SignalEvent(
        id: 'evt-002',
        type: SignalEventType.entryTriggered,
        occurredAt: DateTime.utc(2026, 8, 22, 7, 15),
        source: 'engine',
        marketPrice: '61520.00',
      ),
    ],
    revisions: const [],
    marketSnapshot: fixtureMarketSnapshotFor(
      fixtureSignalSummaries[0].instrument,
      timeframe: fixtureSignalSummaries[0].timeframe,
    ),
    methodologyVersion: '1.0',
    financialDisclaimer: fixtureFinancialDisclaimer,
    originalEntryMin: '61200.00',
    originalEntryMax: '61800.00',
    originalStopLoss: '59800.00',
  ),
  'eth-usdt-short-01j8eth002': SignalDetail(
    summary: fixtureSignalSummaries[1],
    targets: const [
      SignalTarget(sequence: 1, price: '3280.00'),
      SignalTarget(sequence: 2, price: '3180.00'),
    ],
    rationale:
        'Lower-high rejection near prior supply. Short only while price remains below the entry zone high.',
    events: [
      SignalEvent(
        id: 'evt-010',
        type: SignalEventType.published,
        occurredAt: DateTime.utc(2026, 8, 22, 6, 30),
        source: 'admin',
        marketPrice: '3398.00',
      ),
    ],
    revisions: const [],
    marketSnapshot: fixtureMarketSnapshotFor(
      fixtureSignalSummaries[1].instrument,
      timeframe: fixtureSignalSummaries[1].timeframe,
    ),
    methodologyVersion: '1.0',
    financialDisclaimer: fixtureFinancialDisclaimer,
    originalEntryMin: '3420.00',
    originalEntryMax: '3460.00',
    originalStopLoss: '3525.00',
  ),
  'sol-usdt-long-01j8sol003': SignalDetail(
    summary: fixtureSignalSummaries[2],
    targets: const [
      SignalTarget(sequence: 1, price: '188.00'),
      SignalTarget(sequence: 2, price: '196.50'),
    ],
    rationale: 'Range support bounce with improving momentum on lower timeframes.',
    events: [
      SignalEvent(
        id: 'evt-020',
        type: SignalEventType.published,
        occurredAt: DateTime.utc(2026, 8, 21, 20, 0),
        source: 'admin',
        marketPrice: '176.20',
      ),
    ],
    revisions: const [],
    marketSnapshot: fixtureMarketSnapshotFor(
      fixtureSignalSummaries[2].instrument,
      timeframe: fixtureSignalSummaries[2].timeframe,
    ),
    methodologyVersion: '1.0',
    financialDisclaimer: fixtureFinancialDisclaimer,
    originalEntryMin: '178.50',
    originalEntryMax: '181.20',
    originalStopLoss: '172.00',
  ),
  'btc-usdt-long-01j8btc004-closed': SignalDetail(
    summary: fixtureSignalSummaries[3],
    targets: [
      SignalTarget(
        sequence: 1,
        price: '62500.00',
        hitAt: DateTime.utc(2026, 8, 19, 14, 30),
      ),
    ],
    rationale: 'Spot accumulation setup with defined invalidation.',
    events: [
      SignalEvent(
        id: 'evt-030',
        type: SignalEventType.published,
        occurredAt: DateTime.utc(2026, 8, 18, 12, 0),
        source: 'admin',
        marketPrice: '60100.00',
      ),
      SignalEvent(
        id: 'evt-031',
        type: SignalEventType.entryTriggered,
        occurredAt: DateTime.utc(2026, 8, 18, 18, 45),
        source: 'engine',
        marketPrice: '60650.00',
      ),
      SignalEvent(
        id: 'evt-032',
        type: SignalEventType.targetHit,
        occurredAt: DateTime.utc(2026, 8, 19, 14, 30),
        source: 'engine',
        marketPrice: '62510.00',
      ),
    ],
    revisions: const [],
    marketSnapshot: fixtureMarketSnapshotFor(
      fixtureSignalSummaries[3].instrument,
      timeframe: fixtureSignalSummaries[3].timeframe,
    ),
    methodologyVersion: '1.0',
    financialDisclaimer: fixtureFinancialDisclaimer,
    originalEntryMin: '60500.00',
    originalEntryMax: '60800.00',
    originalStopLoss: '59200.00',
  ),
  'eth-usdt-long-01j8eth005-closed': SignalDetail(
    summary: fixtureSignalSummaries[4],
    targets: const [
      SignalTarget(sequence: 1, price: '3350.00'),
    ],
    rationale: 'Momentum continuation attempt after consolidation.',
    events: [
      SignalEvent(
        id: 'evt-040',
        type: SignalEventType.published,
        occurredAt: DateTime.utc(2026, 8, 17, 8, 0),
        source: 'admin',
        marketPrice: '3150.00',
      ),
      SignalEvent(
        id: 'evt-041',
        type: SignalEventType.entryTriggered,
        occurredAt: DateTime.utc(2026, 8, 17, 11, 20),
        source: 'engine',
        marketPrice: '3205.00',
      ),
      SignalEvent(
        id: 'evt-042',
        type: SignalEventType.stopHit,
        occurredAt: DateTime.utc(2026, 8, 17, 22, 10),
        source: 'engine',
        marketPrice: '3095.00',
      ),
    ],
    revisions: [
      SignalRevision(
        revisionNumber: 1,
        changedFields: const {'stop_loss': '3100.00'},
        reason: 'Widened stop after exchange wick; original stop 3080.00 preserved in audit.',
        publishedAt: DateTime.utc(2026, 8, 17, 9, 0),
      ),
    ],
    marketSnapshot: fixtureMarketSnapshotFor(
      fixtureSignalSummaries[4].instrument,
      timeframe: fixtureSignalSummaries[4].timeframe,
    ),
    methodologyVersion: '1.0',
    financialDisclaimer: fixtureFinancialDisclaimer,
    originalEntryMin: '3180.00',
    originalEntryMax: '3220.00',
    originalStopLoss: '3080.00',
  ),
  'sol-usdt-short-01j8sol006-closed': SignalDetail(
    summary: fixtureSignalSummaries[5],
    targets: const [
      SignalTarget(sequence: 1, price: '182.00'),
    ],
    rationale: 'Failed breakdown short; expired without entry trigger.',
    events: [
      SignalEvent(
        id: 'evt-050',
        type: SignalEventType.published,
        occurredAt: DateTime.utc(2026, 8, 10, 16, 0),
        source: 'admin',
        marketPrice: '192.50',
      ),
      SignalEvent(
        id: 'evt-051',
        type: SignalEventType.expired,
        occurredAt: DateTime.utc(2026, 8, 12, 16, 0),
        source: 'engine',
        marketPrice: '190.10',
      ),
    ],
    revisions: const [],
    marketSnapshot: fixtureMarketSnapshotFor(
      fixtureSignalSummaries[5].instrument,
      timeframe: fixtureSignalSummaries[5].timeframe,
    ),
    methodologyVersion: '1.0',
    financialDisclaimer: fixtureFinancialDisclaimer,
    originalEntryMin: '195.00',
    originalEntryMax: '198.00',
    originalStopLoss: '204.00',
  ),
};

SignalCandleSeries buildFixtureSignalCandles(
  String slug, {
  FixtureScenario scenario = FixtureScenario.normal,
}) {
  final detail = fixtureSignalDetails[slug];
  if (detail == null) {
    return const SignalCandleSeries(
      candles: [],
      interval: null,
      lastPrice: null,
      lastPriceAt: null,
      available: false,
      complete: false,
      expectedCandleCount: 0,
      missingCandleCount: 0,
      gaps: [],
      provider: 'mobile-fixture-development',
      developmentProvider: true,
      freshness: CandleFreshness.unavailable,
      source: 'none',
      fetchedAt: null,
      cachedAt: null,
      message: 'No fixture candle range exists for this signal.',
      marketSnapshot: null,
      reconciliationStatus: 'unavailable',
      reconciliationReason: 'No fixture quote or candle range exists for this signal.',
    );
  }

  final interval = switch (detail.summary.timeframe.toUpperCase()) {
    '15M' => const Duration(minutes: 15),
    '30M' => const Duration(minutes: 30),
    '4H' => const Duration(hours: 4),
    '1D' => const Duration(days: 1),
    '1W' => const Duration(days: 7),
    _ => const Duration(hours: 1),
  };
  final intervalLabel = switch (detail.summary.timeframe.toUpperCase()) {
    '15M' => '15m',
    '30M' => '30m',
    '4H' => '4h',
    '1D' => '1d',
    '1W' => '1w',
    _ => '1h',
  };
  final latestEvent = detail.events.isEmpty
      ? detail.summary.publishedAt
      : detail.events
          .map((event) => event.occurredAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
  final end = detail.summary.status.isClosed ? latestEvent : fixtureReferenceTime;
  final start = detail.summary.publishedAt.subtract(interval * 12);
  final entryMin = double.tryParse(detail.summary.entryMin) ?? 100;
  final entryMax = double.tryParse(detail.summary.entryMax) ?? entryMin;
  final base = (entryMin + entryMax) / 2;
  final symbolSeed = detail.summary.instrument.symbol.codeUnits.fold<int>(
    0,
    (value, unit) => value + unit,
  );
  final candles = <OhlcvCandle>[];
  var timestamp = start;
  var index = 0;
  while (!timestamp.isAfter(end)) {
    final openShift = (((index * 17 + symbolSeed) % 31) - 15) / 1000;
    final closeShift = (((index * 11 + symbolSeed) % 13) - 6) / 1400;
    final open = base * (1 + openShift);
    final close = open * (1 + closeShift);
    final high = (open > close ? open : close) *
        (1 + (3 + ((index + symbolSeed) % 5)) / 1000);
    final low = (open < close ? open : close) *
        (1 - (3 + ((index * 3 + symbolSeed) % 5)) / 1000);
    final volume = 1200 + ((index * 379 + symbolSeed) % 8200);
    candles.add(
      OhlcvCandle(
        timestamp: timestamp,
        open: open.toStringAsFixed(2),
        high: high.toStringAsFixed(2),
        low: low.toStringAsFixed(2),
        close: close.toStringAsFixed(2),
        volume: volume.toStringAsFixed(2),
      ),
    );
    timestamp = timestamp.add(interval);
    index++;
  }

  final stale = scenario == FixtureScenario.stale ||
      scenario == FixtureScenario.offline;
  final fetchedAt = stale
      ? fixtureReferenceTime.subtract(const Duration(minutes: 45))
      : fixtureReferenceTime;
  final last = candles.isEmpty ? null : candles.last;
  final snapshot = fixtureMarketSnapshotFor(
    detail.summary.instrument,
    timeframe: detail.summary.timeframe,
    freshness: stale ? CandleFreshness.stale : CandleFreshness.fresh,
  );
  if (last != null) {
    final quote = double.parse(snapshot.price);
    final open = double.parse(last.open);
    final high = double.parse(last.high);
    final low = double.parse(last.low);
    candles[candles.length - 1] = OhlcvCandle(
      timestamp: last.timestamp,
      open: last.open,
      high: math.max(math.max(open, quote), high).toStringAsFixed(2),
      low: math.min(math.min(open, quote), low).toStringAsFixed(2),
      close: snapshot.price,
      volume: last.volume,
    );
  }

  return SignalCandleSeries(
    candles: candles,
    interval: intervalLabel,
    lastPrice: snapshot.price,
    lastPriceAt: snapshot.asOf,
    available: candles.isNotEmpty,
    complete: candles.isNotEmpty,
    expectedCandleCount: candles.length,
    missingCandleCount: 0,
    gaps: const [],
    provider: fixtureMarketProvider,
    developmentProvider: true,
    freshness: stale ? CandleFreshness.stale : CandleFreshness.fresh,
    source: scenario == FixtureScenario.offline ? 'device_cache' : 'fixture',
    fetchedAt: fetchedAt,
    cachedAt: fetchedAt,
    message: stale
        ? 'Deterministic development fixture; the candle range is stale.'
        : 'Deterministic development fixture; this is not production market data.',
    marketSnapshot: snapshot,
    reconciliationStatus: candles.isEmpty ? 'unavailable' : 'matched',
    reconciliationReason: candles.isEmpty
        ? 'No latest candle is available to compare with the header quote.'
        : 'The development quote matches the latest $intervalLabel candle close; the candle timestamp is its interval open.',
  );
}

final List<Ticker> fixtureTickers = [
  Ticker(
    marketSnapshot: fixtureMarketSnapshotFor(_btcInstrument()),
    changePercent24h: '+1.82',
    volume24h: '28450123456.78',
  ),
  Ticker(
    marketSnapshot: fixtureMarketSnapshotFor(_ethInstrument()),
    changePercent24h: '-0.44',
    volume24h: '14890765432.10',
  ),
  Ticker(
    marketSnapshot: fixtureMarketSnapshotFor(_solInstrument()),
    changePercent24h: '+3.15',
    volume24h: '3987654321.09',
  ),
];

final DailyBrief fixtureDailyBrief = DailyBrief(
  title: 'Selective long bias while BTC holds structure',
  summary:
      'Bitcoin is holding above the weekend range with ETH lagging. '
      'Favor defined-risk setups with clear invalidation; avoid oversized leverage in headline-driven sessions.',
  marketState: MarketState.bullish,
  publishedAt: DateTime.utc(2026, 8, 22, 7, 0),
);

final List<ClosedSignalOutcome> fixtureRecentOutcomes = [
  ClosedSignalOutcome(
    slug: 'btc-usdt-long-01j8btc004-closed',
    pairLabel: 'BTC/USDT',
    direction: SignalDirection.long,
    marketType: MarketType.spot,
    outcome: SignalOutcome.win,
    closedAt: DateTime.utc(2026, 8, 19, 14, 30),
    normalizedReturn: '+2.8%',
  ),
  ClosedSignalOutcome(
    slug: 'eth-usdt-long-01j8eth005-closed',
    pairLabel: 'ETH/USDT',
    direction: SignalDirection.long,
    marketType: MarketType.futures,
    outcome: SignalOutcome.loss,
    closedAt: DateTime.utc(2026, 8, 17, 22, 10),
    normalizedReturn: '-3.1%',
  ),
  ClosedSignalOutcome(
    slug: 'sol-usdt-short-01j8sol006-closed',
    pairLabel: 'SOL/USDT',
    direction: SignalDirection.short,
    marketType: MarketType.futures,
    outcome: SignalOutcome.expired,
    closedAt: DateTime.utc(2026, 8, 12, 16, 0),
    normalizedReturn: '—',
  ),
];

final List<WatchlistItem> fixtureWatchlist = [
  WatchlistItem(
    symbol: 'BTCUSDT',
    pairLabel: 'BTC/USDT',
    price: '61500.00',
    changePercent24h: '+1.82',
    updatedAt: DateTime.utc(2026, 8, 22, 8, 4),
    volume24h: '28450123456.78',
    alertPrice: '64000.00',
    alertEnabled: true,
  ),
  WatchlistItem(
    symbol: 'ETHUSDT',
    pairLabel: 'ETH/USDT',
    price: '3440.00',
    changePercent24h: '-0.44',
    updatedAt: DateTime.utc(2026, 8, 22, 8, 3),
    volume24h: '14890765432.10',
  ),
  WatchlistItem(
    symbol: 'SOLUSDT',
    pairLabel: 'SOL/USDT',
    price: '179.80',
    changePercent24h: '+3.15',
    updatedAt: DateTime.utc(2026, 8, 22, 8, 2),
    volume24h: '3987654321.09',
    alertPrice: '185.00',
    alertEnabled: false,
  ),
  WatchlistItem(
    symbol: 'LINKUSDT',
    pairLabel: 'LINK/USDT',
    price: '14.82',
    changePercent24h: '+0.67',
    updatedAt: DateTime.utc(2026, 8, 22, 8, 1),
    volume24h: '512345678.90',
  ),
];

const LegalContent fixtureLegalContent = LegalContent(
  privacyPolicyUrl: 'https://example.com/privacy',
  riskDisclosureUrl: 'https://example.com/risk-disclosure',
  methodologyUrl: 'https://example.com/performance',
  supportUrl: 'https://example.com/support',
  supportEmail: 'support@example.com',
  financialDisclaimer: fixtureFinancialDisclaimer,
);

const int _fixtureMinimumCompletedSetups = 5;
const String _performanceExclusionsNote =
    'Headline performance is calculated without leverage. Fees, spread, '
    'slippage and funding are not included. Cancelled-before-entry and '
    'not-triggered setups are excluded from win-rate denominators. '
    'Ambiguous same-candle outcomes are counted as losses in headline '
    'metrics and also shown separately.';

MarketTypePerformanceSegment _buildFixtureMarketSegment({
  required String range,
  required DateTime cutoff,
  required MarketType marketType,
  required List<SignalSummary> includedSignals,
  required List<ClosedSignalOutcome> closedRecords,
}) {
  final segmentSignals = includedSignals
      .where((signal) => signal.instrument.marketType == marketType)
      .toList(growable: false);
  final segmentRecords = closedRecords
      .where((record) => record.marketType == marketType)
      .toList(growable: false);
  final wins = segmentRecords
      .where((record) => record.outcome == SignalOutcome.win)
      .length;
  final confirmedLosses = segmentRecords
      .where((record) => record.outcome == SignalOutcome.loss)
      .length;
  final ambiguous = segmentRecords
      .where((record) => record.outcome == SignalOutcome.ambiguous)
      .length;
  final headlineLosses = confirmedLosses + ambiguous;
  final completed = wins + headlineLosses;
  final returns = segmentRecords
      .map((record) => double.tryParse(
            record.normalizedReturn.replaceAll('%', '').replaceAll('+', ''),
          ))
      .whereType<double>()
      .toList(growable: false);
  final publishedDates = segmentSignals
      .map((signal) => signal.publishedAt)
      .toList(growable: false)
    ..sort();

  return MarketTypePerformanceSegment(
    rangeLabel: range,
    rangeStart: range == 'all'
        ? (publishedDates.isEmpty ? null : publishedDates.first)
        : cutoff,
    rangeEnd: fixtureReferenceTime,
    marketType: marketType,
    totalPublished: segmentSignals.length,
    triggeredCount: segmentSignals.where((signal) {
      return signal.status == SignalStatus.entryTriggered ||
          signal.status == SignalStatus.targetHit ||
          signal.status == SignalStatus.stopHit ||
          signal.status == SignalStatus.ambiguous;
    }).length,
    completedCount: completed,
    minimumCompletedSetups: _fixtureMinimumCompletedSetups,
    sufficientData: completed >= _fixtureMinimumCompletedSetups,
    wins: wins,
    losses: headlineLosses,
    ambiguousCount: ambiguous,
    winRate: completed > 0 ? wins / completed : null,
    averageReturn: returns.isEmpty
        ? null
        : returns.reduce((left, right) => left + right) / returns.length,
    outcomeDistribution: {
      SignalOutcome.win: wins,
      SignalOutcome.loss: confirmedLosses,
      SignalOutcome.notTriggered: segmentRecords
          .where((record) => record.outcome == SignalOutcome.notTriggered)
          .length,
      SignalOutcome.expired: segmentRecords
          .where((record) => record.outcome == SignalOutcome.expired)
          .length,
      SignalOutcome.cancelled: segmentRecords
          .where((record) => record.outcome == SignalOutcome.cancelled)
          .length,
      SignalOutcome.ambiguous: ambiguous,
    },
    closedRecords: segmentRecords,
    methodologyVersion: '1.0',
    exclusionsNote: _performanceExclusionsNote,
  );
}

PerformanceMetrics buildFixturePerformance({String range = '30d'}) {
  final cutoff = switch (range) {
    '7d' => fixtureReferenceTime.subtract(const Duration(days: 7)),
    '30d' => fixtureReferenceTime.subtract(const Duration(days: 30)),
    '90d' => fixtureReferenceTime.subtract(const Duration(days: 90)),
    _ => DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  };
  final includedSignals = fixtureSignalSummaries
      .where((signal) => !signal.publishedAt.isBefore(cutoff))
      .toList(growable: false);
  final includedSlugs = includedSignals.map((signal) => signal.slug).toSet();
  final closedRecords = fixtureRecentOutcomes
      .where((record) => includedSlugs.contains(record.slug))
      .toList(growable: false);
  final wins = closedRecords
      .where((record) => record.outcome == SignalOutcome.win)
      .length;
  final losses = closedRecords
      .where((record) => record.outcome == SignalOutcome.loss)
      .length;
  final ambiguous = closedRecords
      .where((record) => record.outcome == SignalOutcome.ambiguous)
      .length;
  final returns = closedRecords
      .map((record) => double.tryParse(
            record.normalizedReturn.replaceAll('%', '').replaceAll('+', ''),
          ))
      .whereType<double>()
      .toList(growable: false);
  final averageReturn = returns.isEmpty
      ? 0.0
      : returns.reduce((left, right) => left + right) / returns.length;
  final triggered = includedSignals.where((signal) {
    return signal.status == SignalStatus.entryTriggered ||
        signal.status == SignalStatus.targetHit ||
        signal.status == SignalStatus.stopHit ||
        signal.status == SignalStatus.ambiguous;
  }).length;

  return PerformanceMetrics(
    rangeLabel: range,
    triggeredCount: triggered,
    completedCount: wins + losses + ambiguous,
    totalPublished: includedSignals.length,
    wins: wins,
    losses: losses + ambiguous,
    tp1HitRate: triggered > 0 ? wins / triggered : 0,
    tp1HitCount: wins,
    tp1Eligible: triggered,
    averageReturn: averageReturn,
    maxLosingStreak: losses > 0 ? 1 : 0,
    ambiguousCount: ambiguous,
    outcomeDistribution: {
      SignalOutcome.win: wins,
      SignalOutcome.loss: losses,
      SignalOutcome.notTriggered: 0,
      SignalOutcome.expired: closedRecords
          .where((record) => record.outcome == SignalOutcome.expired)
          .length,
      SignalOutcome.cancelled: closedRecords
          .where((record) => record.outcome == SignalOutcome.cancelled)
          .length,
      SignalOutcome.ambiguous: ambiguous,
    },
    targetHitRates: {
      'TP1': triggered > 0 ? wins / triggered : 0,
      'TP2': 0,
      'TP3': 0,
    },
    closedRecords: closedRecords,
    marketTypeSegments: MarketType.values
        .map(
          (marketType) => _buildFixtureMarketSegment(
            range: range,
            cutoff: cutoff,
            marketType: marketType,
            includedSignals: includedSignals,
            closedRecords: closedRecords,
          ),
        )
        .toList(growable: false),
    unclassifiedPublishedCount: 0,
    unclassifiedClosedCount: 0,
    methodologyVersion: '1.0',
    exclusionsNote: _performanceExclusionsNote,
    financialDisclaimer: fixtureFinancialDisclaimer,
  );
}

HomeData buildFixtureHome({FixtureScenario scenario = FixtureScenario.normal}) {
  final active = fixtureSignalSummaries.where((s) => s.status.isActive).toList();

  return HomeData(
    serviceHealth: switch (scenario) {
      FixtureScenario.offline => ServiceHealth.offline,
      FixtureScenario.stale => ServiceHealth.stale,
      _ => ServiceHealth.healthy,
    },
    serviceMessage: switch (scenario) {
      FixtureScenario.offline => 'Showing cached data. Connect to refresh market prices.',
      FixtureScenario.stale =>
        'Market data is older than expected. Prices may not reflect the latest tick.',
      _ => 'Market data is current.',
    },
    marketState: fixtureDailyBrief.marketState,
    marketUpdatedAt: scenario == FixtureScenario.stale
        ? DateTime.utc(2026, 8, 22, 7, 30)
        : DateTime.utc(2026, 8, 22, 8, 4),
    tickers: fixtureTickers,
    activeSignals: scenario == FixtureScenario.emptyActive ? [] : active,
    dailyBrief: fixtureDailyBrief,
    recentOutcomes: fixtureRecentOutcomes,
    watchlistMovers: fixtureWatchlist.take(3).map((w) {
      final instrument = fixtureSearchableInstruments.firstWhere(
        (candidate) => candidate.symbol == w.symbol,
      );
      return Ticker(
        marketSnapshot: fixtureMarketSnapshotFor(instrument),
        changePercent24h: w.changePercent24h,
        volume24h: w.volume24h,
      );
    }).toList(),
    marketData: MarketDataState(
      provider: fixtureMarketProvider,
      source: scenario == FixtureScenario.offline ? 'device_cache' : 'fixture',
      mode: 'development',
      developmentData: true,
      freshness: switch (scenario) {
        FixtureScenario.offline => ServiceHealth.offline,
        FixtureScenario.stale => ServiceHealth.stale,
        _ => ServiceHealth.healthy,
      },
      asOf: scenario == FixtureScenario.stale
          ? DateTime.utc(2026, 8, 22, 7, 30)
          : DateTime.utc(2026, 8, 22, 8, 4),
      message: 'Deterministic local fixtures are active; values are not production market data.',
    ),
  );
}

List<SignalSummary> filterSignals({
  FeedFilterStatus status = FeedFilterStatus.active,
  MarketType? marketType,
  SignalDirection? direction,
  RiskLevel? risk,
  String search = '',
}) {
  Iterable<SignalSummary> results = fixtureSignalSummaries;

  results = switch (status) {
    FeedFilterStatus.active => results.where((s) => s.status.isActive),
    FeedFilterStatus.closed => results.where((s) => s.status.isClosed),
    FeedFilterStatus.all => results,
  };

  if (marketType != null) {
    results = results.where((s) => s.instrument.marketType == marketType);
  }
  if (direction != null) {
    results = results.where((s) => s.direction == direction);
  }
  if (risk != null) {
    results = results.where((s) => s.riskLevel == risk);
  }
  if (search.isNotEmpty) {
    final query = search.toLowerCase();
    results = results.where(
      (s) =>
          s.instrument.symbol.toLowerCase().contains(query) ||
          s.instrument.pairLabel.toLowerCase().contains(query),
    );
  }

  final list = results.toList();
  if (status == FeedFilterStatus.closed) {
    list.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
  } else {
    list.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
  }
  return list;
}

const List<Instrument> fixtureSearchableInstruments = [
  Instrument(
    symbol: 'BTCUSDT',
    exchange: 'Binance',
    marketType: MarketType.spot,
    baseAsset: 'BTC',
    quoteAsset: 'USDT',
  ),
  Instrument(
    symbol: 'ETHUSDT',
    exchange: 'Binance',
    marketType: MarketType.spot,
    baseAsset: 'ETH',
    quoteAsset: 'USDT',
  ),
  Instrument(
    symbol: 'SOLUSDT',
    exchange: 'Binance',
    marketType: MarketType.futures,
    baseAsset: 'SOL',
    quoteAsset: 'USDT',
  ),
  Instrument(
    symbol: 'LINKUSDT',
    exchange: 'Binance',
    marketType: MarketType.spot,
    baseAsset: 'LINK',
    quoteAsset: 'USDT',
  ),
  Instrument(
    symbol: 'AVAXUSDT',
    exchange: 'Binance',
    marketType: MarketType.futures,
    baseAsset: 'AVAX',
    quoteAsset: 'USDT',
  ),
];
