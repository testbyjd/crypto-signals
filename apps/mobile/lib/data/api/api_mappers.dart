import '../../data/models/enums.dart';
import '../../data/models/models.dart';

DateTime parseUtcTimestamp(String? value, {DateTime? fallback}) {
  if (value == null || value.isEmpty) {
    return fallback ?? DateTime.now().toUtc();
  }
  return DateTime.parse(value).toUtc();
}

DateTime? parseNullableUtcTimestamp(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toUtc();
}

DateTime _requiredCandleTimestamp(Object? value) {
  final parsed = parseNullableUtcTimestamp(value);
  if (parsed == null) {
    throw const FormatException('OHLC candle timestamp is missing or invalid.');
  }
  return parsed;
}

String _requiredCandleDecimal(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is! String || value.isEmpty || double.tryParse(value) == null) {
    throw FormatException('OHLC candle $field is missing or invalid.');
  }
  return value;
}

MarketType? parseNullableMarketType(String? value) {
  final normalized = value?.toUpperCase();
  if (normalized == null || normalized.isEmpty) return null;

  for (final marketType in MarketType.values) {
    if (marketType.apiValue == normalized) return marketType;
  }

  return null;
}

SignalDirection parseDirection(String? value) {
  return SignalDirection.values.firstWhere(
    (item) => item.apiValue == (value ?? '').toUpperCase(),
    orElse: () => SignalDirection.long,
  );
}

SignalStatus parseSignalStatus(String? value) {
  return SignalStatus.values.firstWhere(
    (item) => item.apiValue == (value ?? '').toUpperCase(),
    orElse: () => SignalStatus.published,
  );
}

RiskLevel parseRiskLevel(String? value) {
  return RiskLevel.values.firstWhere(
    (item) => item.apiValue == (value ?? '').toUpperCase(),
    orElse: () => RiskLevel.medium,
  );
}

MarketState parseMarketState(String? value) {
  final normalized = (value ?? 'NEUTRAL').toUpperCase();
  return switch (normalized) {
    'BULLISH' => MarketState.bullish,
    'VOLATILE' => MarketState.volatile,
    'RISK_OFF' || 'RISK-OFF' || 'RISKOFF' => MarketState.riskOff,
    _ => MarketState.neutral,
  };
}

SignalEventType parseSignalEventType(String? value) {
  return SignalEventType.values.firstWhere(
    (item) => item.apiValue == (value ?? '').toUpperCase(),
    orElse: () => SignalEventType.published,
  );
}

ServiceHealth parseServiceHealth(String? status) {
  return switch ((status ?? '').toLowerCase()) {
    'healthy' || 'fresh' => ServiceHealth.healthy,
    'degraded' || 'delayed' => ServiceHealth.delayed,
    'stale' => ServiceHealth.stale,
    'offline' || 'unavailable' => ServiceHealth.offline,
    _ => ServiceHealth.delayed,
  };
}

CandleFreshness parseCandleFreshness(String? status) {
  return switch ((status ?? '').toLowerCase()) {
    'fresh' => CandleFreshness.fresh,
    'stale' => CandleFreshness.stale,
    _ => CandleFreshness.unavailable,
  };
}

MarketSnapshot mapMarketSnapshot(
  Map<String, dynamic> json, {
  required String fallbackSymbol,
  required String fallbackExchange,
  required String fallbackTimeframe,
  required String fallbackPrice,
  required DateTime fallbackAsOf,
}) {
  return MarketSnapshot(
    provider: json['provider'] as String? ?? 'unknown',
    source: json['source'] as String? ?? 'unknown',
    symbol: json['symbol'] as String? ?? fallbackSymbol,
    exchange: json['exchange'] as String? ?? fallbackExchange,
    timeframe: json['timeframe'] as String? ?? fallbackTimeframe,
    price: json['price'] as String? ?? fallbackPrice,
    asOf: parseUtcTimestamp(json['asOf'] as String?, fallback: fallbackAsOf),
    freshness: parseCandleFreshness(json['freshness'] as String?),
    developmentData: json['developmentData'] as bool? ?? false,
  );
}

MarketDataState mapMarketDataState(
  Map<String, dynamic> json, {
  bool fromCache = false,
}) {
  final rawFreshness = parseServiceHealth(json['freshness'] as String?);
  return MarketDataState(
    provider: json['provider'] as String? ?? 'unknown',
    source: fromCache
        ? 'device_cache'
        : (json['source'] as String? ?? 'unknown'),
    mode: json['mode'] as String? ?? 'production',
    developmentData: json['developmentData'] as bool? ?? false,
    freshness: fromCache ? ServiceHealth.offline : rawFreshness,
    asOf: parseNullableUtcTimestamp(json['asOf']),
    message: json['message'] as String?,
  );
}

ServiceHealth deriveMarketFreshness({
  required ServiceHealth providerHealth,
  required DateTime updatedAt,
  required DateTime serverTime,
  bool fromCache = false,
}) {
  if (fromCache || providerHealth == ServiceHealth.offline) {
    return ServiceHealth.offline;
  }
  final rawAge = serverTime.toUtc().difference(updatedAt.toUtc());
  final age = rawAge.isNegative ? Duration.zero : rawAge;
  if (age > const Duration(minutes: 15)) {
    return ServiceHealth.stale;
  }
  if (providerHealth == ServiceHealth.delayed ||
      age > const Duration(minutes: 2)) {
    return ServiceHealth.delayed;
  }
  return ServiceHealth.healthy;
}

Instrument mapInstrument(Map<String, dynamic> json) {
  final symbol = json['symbol'] as String? ?? '';
  final marketType = parseNullableMarketType(json['marketType'] as String?);
  final parts = _splitSymbol(symbol);
  return Instrument(
    symbol: symbol,
    exchange: json['exchange'] as String? ?? 'Exchange',
    marketType: marketType,
    baseAsset: json['baseAsset'] as String? ?? parts.$1,
    quoteAsset: json['quoteAsset'] as String? ?? parts.$2,
  );
}

(String, String) _splitSymbol(String symbol) {
  if (symbol.endsWith('USDT')) {
    return (symbol.substring(0, symbol.length - 4), 'USDT');
  }
  if (symbol.length > 3) {
    return (
      symbol.substring(0, symbol.length - 3),
      symbol.substring(symbol.length - 3),
    );
  }
  return (symbol, '');
}

SignalSummary mapSignalSummary(Map<String, dynamic> json) {
  final entryZone = json['entryZone'] as Map<String, dynamic>? ?? {};
  return SignalSummary(
    id: json['id'] as String? ?? '',
    slug: json['slug'] as String? ?? '',
    instrument: mapInstrument(
      json['instrument'] as Map<String, dynamic>? ?? {},
    ),
    direction: parseDirection(json['direction'] as String?),
    status: parseSignalStatus(json['status'] as String?),
    entryMin: entryZone['min'] as String? ?? '0',
    entryMax: entryZone['max'] as String? ?? '0',
    stopLoss: json['stopLoss'] as String? ?? '0',
    nearestTarget: json['nearestTarget'] as String? ?? '0',
    riskLevel: parseRiskLevel(json['riskLevel'] as String?),
    timeframe: json['timeframe'] as String? ?? '',
    publishedAt: parseUtcTimestamp(json['publishedAt'] as String?),
    expiresAt: parseUtcTimestamp(json['expiresAt'] as String?),
    progressPercent: (json['progressPercent'] as num?)?.toDouble() ?? 0,
  );
}

SignalDetail mapSignalDetail(Map<String, dynamic> json) {
  final summary = mapSignalSummary(json);
  final targets = (json['targets'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(
        (target) => SignalTarget(
          sequence: target['sequence'] as int? ?? 0,
          price: target['price'] as String? ?? '0',
          hitAt: target['hitAt'] == null
              ? null
              : parseUtcTimestamp(target['hitAt'] as String?),
        ),
      )
      .toList();
  final events = (json['events'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(
        (event) => SignalEvent(
          id: event['id'] as String? ?? '',
          type: parseSignalEventType(event['type'] as String?),
          occurredAt: parseUtcTimestamp(event['occurredAt'] as String?),
          source: event['source'] as String? ?? 'system',
          marketPrice: event['marketPrice'] as String?,
          reason: event['reason'] as String?,
          isRevision:
              (event['type'] as String? ?? '') == 'CORRECTION_PUBLISHED',
        ),
      )
      .toList();
  SignalEvent? latestPricedEvent;
  for (final event in events) {
    if (event.marketPrice == null) continue;
    if (latestPricedEvent == null ||
        event.occurredAt.isAfter(latestPricedEvent.occurredAt)) {
      latestPricedEvent = event;
    }
  }
  final apiCurrentPrice = json['currentPrice'] as String?;
  final apiPriceUpdatedAt = json['priceUpdatedAt'] as String?;
  final fallbackPrice =
      apiCurrentPrice ?? latestPricedEvent?.marketPrice ?? summary.entryMin;
  final fallbackAsOf = parseUtcTimestamp(
    apiPriceUpdatedAt,
    fallback: latestPricedEvent?.occurredAt ?? summary.publishedAt,
  );
  final snapshotJson =
      json['marketSnapshot'] as Map<String, dynamic>? ?? const {};

  return SignalDetail(
    summary: summary,
    targets: targets,
    rationale: json['rationale'] as String? ?? '',
    events: events,
    revisions: const [],
    marketSnapshot: mapMarketSnapshot(
      snapshotJson,
      fallbackSymbol: summary.instrument.symbol,
      fallbackExchange: summary.instrument.exchange,
      fallbackTimeframe: summary.timeframe,
      fallbackPrice: fallbackPrice,
      fallbackAsOf: fallbackAsOf,
    ),
    methodologyVersion: json['methodologyVersion'] as String? ?? '1.0',
    financialDisclaimer: json['financialDisclaimer'] as String? ?? '',
    originalEntryMin: summary.entryMin,
    originalEntryMax: summary.entryMax,
    originalStopLoss: summary.stopLoss,
  );
}

SignalCandleSeries mapSignalCandleSeries(Map<String, dynamic> envelope) {
  final data = envelope['data'] as Map<String, dynamic>? ?? {};
  final meta = envelope['meta'] as Map<String, dynamic>? ?? {};
  final freshness = meta['freshness'] as Map<String, dynamic>? ?? {};
  final completeness = meta['completeness'] as Map<String, dynamic>? ?? {};
  final candles = (data['candles'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(
        (candle) => OhlcvCandle(
          timestamp: _requiredCandleTimestamp(candle['timestamp']),
          open: _requiredCandleDecimal(candle, 'open'),
          high: _requiredCandleDecimal(candle, 'high'),
          low: _requiredCandleDecimal(candle, 'low'),
          close: _requiredCandleDecimal(candle, 'close'),
          volume: _requiredCandleDecimal(candle, 'volume'),
        ),
      )
      .toList(growable: false);
  final gaps = (completeness['gaps'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(
        (gap) => CandleGap(
          from: _requiredCandleTimestamp(gap['from']),
          to: _requiredCandleTimestamp(gap['to']),
          missingCandleCount: gap['missingCandleCount'] as int? ?? 0,
        ),
      )
      .toList(growable: false);
  final freshnessStatus = parseCandleFreshness(freshness['status'] as String?);
  final reconciliation =
      meta['priceReconciliation'] as Map<String, dynamic>? ?? const {};
  final fallbackPrice =
      data['lastPrice'] as String? ??
      (candles.isEmpty ? '0' : candles.last.close);
  final fallbackAsOf =
      parseNullableUtcTimestamp(data['lastPriceAt']) ??
      (candles.isEmpty ? DateTime.now().toUtc() : candles.last.timestamp);
  final snapshotJson =
      data['marketSnapshot'] as Map<String, dynamic>? ?? const {};
  final snapshot = snapshotJson.isEmpty
      ? null
      : mapMarketSnapshot(
          snapshotJson,
          fallbackSymbol: data['symbol'] as String? ?? '',
          fallbackExchange: data['exchange'] as String? ?? '',
          fallbackTimeframe: data['timeframe'] as String? ?? '',
          fallbackPrice: fallbackPrice,
          fallbackAsOf: fallbackAsOf,
        );

  return SignalCandleSeries(
    candles: candles,
    interval: data['interval'] as String?,
    lastPrice: data['lastPrice'] as String?,
    lastPriceAt: parseNullableUtcTimestamp(data['lastPriceAt']),
    available: meta['availability'] == 'available',
    complete: completeness['complete'] as bool? ?? false,
    expectedCandleCount: completeness['expectedCandleCount'] as int? ?? 0,
    missingCandleCount: completeness['missingCandleCount'] as int? ?? 0,
    gaps: gaps,
    provider: meta['provider'] as String? ?? 'unknown',
    developmentProvider: meta['developmentProvider'] as bool? ?? false,
    freshness: freshnessStatus,
    source: freshness['source'] as String? ?? 'none',
    fetchedAt: parseNullableUtcTimestamp(freshness['fetchedAt']),
    cachedAt: parseNullableUtcTimestamp(freshness['cachedAt']),
    message: meta['message'] as String?,
    marketSnapshot: snapshot,
    reconciliationStatus: reconciliation['status'] as String? ?? 'unavailable',
    reconciliationReason:
        reconciliation['reason'] as String? ??
        'The quote and latest candle timestamps are shown separately.',
  );
}

Ticker mapTicker(Map<String, dynamic> json) {
  final price = json['lastPrice'] as String? ?? json['price'] as String? ?? '0';
  final asOf = parseUtcTimestamp(
    json['cachedAt'] as String? ?? json['updatedAt'] as String?,
  );
  final snapshotJson =
      json['marketSnapshot'] as Map<String, dynamic>? ?? const {};
  return Ticker(
    marketSnapshot: mapMarketSnapshot(
      snapshotJson,
      fallbackSymbol: json['symbol'] as String? ?? '',
      fallbackExchange: json['exchange'] as String? ?? 'Exchange',
      fallbackTimeframe: 'QUOTE',
      fallbackPrice: price,
      fallbackAsOf: asOf,
    ),
    changePercent24h: json['changePercent24h'] as String? ?? '0.00',
    volume24h: json['volume24h'] as String?,
  );
}

DailyBrief mapDailyBrief(Map<String, dynamic> json) {
  return DailyBrief(
    title: json['title'] as String? ?? 'Daily brief',
    summary: json['summary'] as String? ?? '',
    marketState: parseMarketState(json['marketState'] as String?),
    publishedAt: parseUtcTimestamp(json['publishedAt'] as String?),
  );
}

ClosedSignalOutcome mapClosedOutcome(SignalSummary summary) {
  return ClosedSignalOutcome(
    slug: summary.slug,
    pairLabel: summary.instrument.pairLabel,
    direction: summary.direction,
    marketType: summary.instrument.marketType,
    outcome: _outcomeFromStatus(summary.status),
    closedAt: summary.publishedAt,
    normalizedReturn: '—',
  );
}

SignalOutcome parseSignalOutcome(String? value) {
  return switch ((value ?? '').toUpperCase()) {
    'WIN' => SignalOutcome.win,
    'LOSS' => SignalOutcome.loss,
    'AMBIGUOUS' => SignalOutcome.ambiguous,
    'EXPIRED' => SignalOutcome.expired,
    'CANCELLED' => SignalOutcome.cancelled,
    _ => SignalOutcome.notTriggered,
  };
}

ClosedSignalOutcome mapPerformanceClosedRecord(Map<String, dynamic> json) {
  final rawReturn = json['normalizedReturn'] as String?;
  final parsedReturn = double.tryParse(rawReturn ?? '');
  final displayReturn = parsedReturn == null
      ? '—'
      : '${parsedReturn > 0 ? '+' : ''}${parsedReturn.toStringAsFixed(2)}%';
  return ClosedSignalOutcome(
    slug: json['slug'] as String? ?? '',
    pairLabel: json['pairLabel'] as String? ?? '',
    direction: parseDirection(json['direction'] as String?),
    marketType: parseNullableMarketType(json['marketType'] as String?),
    outcome: parseSignalOutcome(json['outcome'] as String?),
    closedAt: parseUtcTimestamp(json['closedAt'] as String?),
    normalizedReturn: displayReturn,
  );
}

Map<SignalOutcome, int> _mapPerformanceOutcomeDistribution(
  Map<String, dynamic> json, {
  required int wins,
  required int confirmedLosses,
  required int expired,
  required int cancelled,
  required int notTriggered,
  required int ambiguous,
}) {
  final distribution =
      json['outcomeDistribution'] as Map<String, dynamic>? ?? const {};

  return {
    SignalOutcome.win: distribution['WIN'] as int? ?? wins,
    SignalOutcome.loss: distribution['LOSS'] as int? ?? confirmedLosses,
    SignalOutcome.expired: distribution['EXPIRED'] as int? ?? expired,
    SignalOutcome.cancelled: distribution['CANCELLED'] as int? ?? cancelled,
    SignalOutcome.notTriggered:
        distribution['NOT_TRIGGERED'] as int? ?? notTriggered,
    SignalOutcome.ambiguous: distribution['AMBIGUOUS'] as int? ?? ambiguous,
  };
}

MarketTypePerformanceSegment? mapMarketTypePerformanceSegment(
  Map<String, dynamic> json,
) {
  final marketType = parseNullableMarketType(json['marketType'] as String?);
  final rangeEnd = parseNullableUtcTimestamp(json['rangeEnd']);
  final minimumCompletedSetups = json['minimumCompletedSetups'] as int?;
  if (marketType == null ||
      rangeEnd == null ||
      minimumCompletedSetups == null) {
    return null;
  }

  final wins = json['wins'] as int? ?? 0;
  final headlineLosses = json['losses'] as int? ?? 0;
  final expired = json['expired'] as int? ?? 0;
  final cancelled = json['cancelled'] as int? ?? 0;
  final notTriggered = json['notTriggered'] as int? ?? 0;
  final ambiguous = json['ambiguous'] as int? ?? 0;
  final confirmedLosses =
      json['confirmedLosses'] as int? ??
      (headlineLosses - ambiguous).clamp(0, headlineLosses).toInt();

  return MarketTypePerformanceSegment(
    rangeLabel: json['range'] as String? ?? '',
    rangeStart: parseNullableUtcTimestamp(json['rangeStart']),
    rangeEnd: rangeEnd,
    marketType: marketType,
    totalPublished:
        json['publishedCount'] as int? ?? json['sampleSize'] as int? ?? 0,
    triggeredCount: json['triggeredCount'] as int? ?? 0,
    completedCount: json['completedCount'] as int? ?? 0,
    minimumCompletedSetups: minimumCompletedSetups,
    sufficientData: json['sufficientData'] as bool? ?? false,
    wins: wins,
    losses: headlineLosses,
    ambiguousCount: ambiguous,
    winRate: double.tryParse(json['winRate'] as String? ?? ''),
    averageReturn: double.tryParse(json['averageReturn'] as String? ?? ''),
    outcomeDistribution: _mapPerformanceOutcomeDistribution(
      json,
      wins: wins,
      confirmedLosses: confirmedLosses,
      expired: expired,
      cancelled: cancelled,
      notTriggered: notTriggered,
      ambiguous: ambiguous,
    ),
    closedRecords: (json['closedRecords'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(mapPerformanceClosedRecord)
        .toList(growable: false),
    methodologyVersion: json['methodologyVersion'] as String? ?? '',
    exclusionsNote: json['exclusionsNote'] as String? ?? '',
  );
}

SignalOutcome _outcomeFromStatus(SignalStatus status) {
  return switch (status) {
    SignalStatus.targetHit => SignalOutcome.win,
    SignalStatus.stopHit => SignalOutcome.loss,
    SignalStatus.expired => SignalOutcome.expired,
    SignalStatus.cancelled => SignalOutcome.cancelled,
    SignalStatus.ambiguous => SignalOutcome.ambiguous,
    SignalStatus.published ||
    SignalStatus.entryTriggered => SignalOutcome.notTriggered,
  };
}

PerformanceMetrics mapPerformanceMetrics(Map<String, dynamic> json) {
  final wins = json['wins'] as int? ?? 0;
  final losses = json['losses'] as int? ?? 0;
  final expired = json['expired'] as int? ?? 0;
  final cancelled = json['cancelled'] as int? ?? 0;
  final notTriggered = json['notTriggered'] as int? ?? 0;
  final ambiguous = json['ambiguous'] as int? ?? 0;
  final confirmedLosses =
      json['confirmedLosses'] as int? ??
      (losses - ambiguous).clamp(0, losses).toInt();
  final triggered =
      json['triggeredCount'] as int? ?? json['sampleSize'] as int? ?? 0;
  final published =
      json['publishedCount'] as int? ?? json['sampleSize'] as int? ?? 0;
  final tp1HitCount = json['tp1HitCount'] as int? ?? 0;
  final tp1Eligible = json['tp1Eligible'] as int? ?? triggered;
  final tp1HitRate =
      double.tryParse(json['tp1HitRate'] as String? ?? '') ??
      (tp1Eligible > 0 ? tp1HitCount / tp1Eligible : 0);

  return PerformanceMetrics(
    rangeLabel: json['range'] as String? ?? '30d',
    triggeredCount: triggered,
    completedCount: json['completedCount'] as int? ?? wins + losses,
    totalPublished: published,
    wins: wins,
    losses: losses,
    tp1HitRate: tp1HitRate,
    tp1HitCount: tp1HitCount,
    tp1Eligible: tp1Eligible,
    averageReturn: double.tryParse(json['averageReturn'] as String? ?? '') ?? 0,
    maxLosingStreak: json['maxLosingStreak'] as int? ?? 0,
    ambiguousCount: ambiguous,
    outcomeDistribution: _mapPerformanceOutcomeDistribution(
      json,
      wins: wins,
      confirmedLosses: confirmedLosses,
      expired: expired,
      cancelled: cancelled,
      notTriggered: notTriggered,
      ambiguous: ambiguous,
    ),
    targetHitRates: {
      'TP1': tp1HitRate,
      'TP2': tp1Eligible > 0
          ? (json['tp2HitCount'] as int? ?? 0) / tp1Eligible
          : 0,
      'TP3': tp1Eligible > 0
          ? (json['tp3HitCount'] as int? ?? 0) / tp1Eligible
          : 0,
    },
    closedRecords: (json['closedRecords'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(mapPerformanceClosedRecord)
        .toList(growable: false),
    marketTypeSegments: (json['marketTypeSegments'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(mapMarketTypePerformanceSegment)
        .whereType<MarketTypePerformanceSegment>()
        .toList(growable: false),
    unclassifiedPublishedCount: json['unclassifiedPublishedCount'] as int? ?? 0,
    unclassifiedClosedCount: json['unclassifiedClosedCount'] as int? ?? 0,
    methodologyVersion: json['methodologyVersion'] as String? ?? '1.0',
    exclusionsNote: json['exclusionsNote'] as String? ?? '',
    financialDisclaimer: json['financialDisclaimer'] as String? ?? '',
  );
}

LegalContent mapLegalContent(Map<String, dynamic> json) {
  return LegalContent(
    privacyPolicyUrl: json['privacyPolicyUrl'] as String? ?? '',
    riskDisclosureUrl: json['riskDisclosureUrl'] as String? ?? '',
    methodologyUrl: json['performanceUrl'] as String? ?? '',
    supportUrl: json['supportUrl'] as String? ?? '',
    supportEmail: json['supportEmail'] as String? ?? '[SUPPORT EMAIL]',
    financialDisclaimer: json['financialDisclaimer'] as String? ?? '',
  );
}

HomeData mapHomeData({
  required Map<String, dynamic> homeJson,
  required Map<String, dynamic> bootstrapJson,
  DailyBrief? dailyBrief,
  List<Ticker> watchlistMovers = const [],
  bool fromCache = false,
  DateTime? serverTime,
}) {
  final marketHealth =
      bootstrapJson['marketDataHealth'] as Map<String, dynamic>? ?? {};
  final marketDataJson =
      bootstrapJson['marketData'] as Map<String, dynamic>? ??
      {
        'provider': marketHealth['provider'],
        'source': 'provider',
        'mode': 'production',
        'developmentData': false,
        'freshness': marketHealth['status'],
        'asOf': marketHealth['lastSuccessAt'],
        'message': marketHealth['message'],
      };
  final marketDataState = mapMarketDataState(
    marketDataJson,
    fromCache: fromCache,
  );
  final marketPulse = (homeJson['marketPulse'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(mapTicker)
      .toList();
  final activeSignals = (homeJson['activeSignals'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(mapSignalSummary)
      .toList();
  final recentOutcomes = (homeJson['recentOutcomes'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(mapSignalSummary)
      .map(mapClosedOutcome)
      .toList();

  final cacheTimestamps =
      homeJson['cacheTimestamps'] as Map<String, dynamic>? ?? {};
  final marketUpdatedAt = parseUtcTimestamp(
    cacheTimestamps['marketData'] as String? ??
        marketHealth['lastSuccessAt'] as String?,
  );
  final health = marketDataState.freshness;
  final message = fromCache
      ? 'Showing cached data while offline. Live prices and new setups may be stale.'
      : (marketDataState.message ??
            marketHealth['message'] as String? ??
            switch (health) {
              ServiceHealth.healthy => 'Market data is current.',
              ServiceHealth.delayed =>
                'Market data is delayed. Prices are cached snapshots.',
              ServiceHealth.stale =>
                'Market data is stale. Check timestamps before using prices.',
              ServiceHealth.offline =>
                'Unable to reach the service. Showing cached data.',
            });
  final briefData =
      dailyBrief ??
      (bootstrapJson['dailyBrief'] == null
          ? null
          : mapDailyBrief(
              bootstrapJson['dailyBrief'] as Map<String, dynamic>,
            )) ??
      DailyBrief(
        title: 'Daily brief unavailable',
        summary: 'Pull to refresh when you are back online.',
        marketState: parseMarketState(homeJson['marketState'] as String?),
        publishedAt: marketUpdatedAt,
      );

  return HomeData(
    serviceHealth: health,
    serviceMessage: message,
    marketState: parseMarketState(homeJson['marketState'] as String?),
    marketUpdatedAt: marketUpdatedAt,
    tickers: marketPulse,
    activeSignals: activeSignals,
    dailyBrief: briefData,
    recentOutcomes: recentOutcomes,
    watchlistMovers: watchlistMovers,
    marketData: marketDataState,
  );
}
