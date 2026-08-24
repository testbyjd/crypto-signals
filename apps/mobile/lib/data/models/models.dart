import 'enums.dart';

class Instrument {
  const Instrument({
    required this.symbol,
    required this.exchange,
    required this.marketType,
    required this.baseAsset,
    required this.quoteAsset,
  });

  final String symbol;
  final String exchange;
  final MarketType? marketType;
  final String baseAsset;
  final String quoteAsset;

  String get pairLabel => '$baseAsset/$quoteAsset';
}

class SignalTarget {
  const SignalTarget({
    required this.sequence,
    required this.price,
    this.hitAt,
  });

  final int sequence;
  final String price;
  final DateTime? hitAt;
}

class SignalEvent {
  const SignalEvent({
    required this.id,
    required this.type,
    required this.occurredAt,
    required this.source,
    this.marketPrice,
    this.reason,
    this.isRevision = false,
  });

  final String id;
  final SignalEventType type;
  final DateTime occurredAt;
  final String source;
  final String? marketPrice;
  final String? reason;
  final bool isRevision;
}

class SignalRevision {
  const SignalRevision({
    required this.revisionNumber,
    required this.changedFields,
    required this.reason,
    required this.publishedAt,
  });

  final int revisionNumber;
  final Map<String, String> changedFields;
  final String reason;
  final DateTime publishedAt;
}

class SignalSummary {
  const SignalSummary({
    required this.id,
    required this.slug,
    required this.instrument,
    required this.direction,
    required this.status,
    required this.entryMin,
    required this.entryMax,
    required this.stopLoss,
    required this.nearestTarget,
    required this.riskLevel,
    required this.timeframe,
    required this.publishedAt,
    required this.expiresAt,
    this.progressPercent = 0,
  });

  final String id;
  final String slug;
  final Instrument instrument;
  final SignalDirection direction;
  final SignalStatus status;
  final String entryMin;
  final String entryMax;
  final String stopLoss;
  final String nearestTarget;
  final RiskLevel riskLevel;
  final String timeframe;
  final DateTime publishedAt;
  final DateTime expiresAt;
  final double progressPercent;

  String get entryZoneLabel => '$entryMin – $entryMax';
}

class SignalDetail {
  const SignalDetail({
    required this.summary,
    required this.targets,
    required this.rationale,
    required this.events,
    required this.revisions,
    required this.marketSnapshot,
    required this.methodologyVersion,
    required this.financialDisclaimer,
    required this.originalEntryMin,
    required this.originalEntryMax,
    required this.originalStopLoss,
  });

  final SignalSummary summary;
  final List<SignalTarget> targets;
  final String rationale;
  final List<SignalEvent> events;
  final List<SignalRevision> revisions;
  final MarketSnapshot marketSnapshot;
  String get currentPrice => marketSnapshot.price;
  DateTime get priceUpdatedAt => marketSnapshot.asOf;
  final String methodologyVersion;
  final String financialDisclaimer;
  final String originalEntryMin;
  final String originalEntryMax;
  final String originalStopLoss;

  SignalDetail withMarketSnapshot(MarketSnapshot snapshot) {
    return SignalDetail(
      summary: summary,
      targets: targets,
      rationale: rationale,
      events: events,
      revisions: revisions,
      marketSnapshot: snapshot,
      methodologyVersion: methodologyVersion,
      financialDisclaimer: financialDisclaimer,
      originalEntryMin: originalEntryMin,
      originalEntryMax: originalEntryMax,
      originalStopLoss: originalStopLoss,
    );
  }
}

class MarketSnapshot {
  const MarketSnapshot({
    required this.provider,
    required this.source,
    required this.symbol,
    required this.exchange,
    required this.timeframe,
    required this.price,
    required this.asOf,
    required this.freshness,
    required this.developmentData,
  });

  final String provider;
  final String source;
  final String symbol;
  final String exchange;
  final String timeframe;
  final String price;
  final DateTime asOf;
  final CandleFreshness freshness;
  final bool developmentData;
}

class MarketDataState {
  const MarketDataState({
    required this.provider,
    required this.source,
    required this.mode,
    required this.developmentData,
    required this.freshness,
    required this.asOf,
    required this.message,
  });

  final String provider;
  final String source;
  final String mode;
  final bool developmentData;
  final ServiceHealth freshness;
  final DateTime? asOf;
  final String? message;
}

class OhlcvCandle {
  const OhlcvCandle({
    required this.timestamp,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  final DateTime timestamp;
  final String open;
  final String high;
  final String low;
  final String close;
  final String volume;
}

class CandleGap {
  const CandleGap({
    required this.from,
    required this.to,
    required this.missingCandleCount,
  });

  final DateTime from;
  final DateTime to;
  final int missingCandleCount;
}

class SignalCandleSeries {
  const SignalCandleSeries({
    required this.candles,
    required this.interval,
    required this.lastPrice,
    required this.lastPriceAt,
    required this.available,
    required this.complete,
    required this.expectedCandleCount,
    required this.missingCandleCount,
    required this.gaps,
    required this.provider,
    required this.developmentProvider,
    required this.freshness,
    required this.source,
    required this.fetchedAt,
    required this.cachedAt,
    required this.message,
    required this.marketSnapshot,
    required this.reconciliationStatus,
    required this.reconciliationReason,
  });

  final List<OhlcvCandle> candles;
  final String? interval;
  final String? lastPrice;
  final DateTime? lastPriceAt;
  final bool available;
  final bool complete;
  final int expectedCandleCount;
  final int missingCandleCount;
  final List<CandleGap> gaps;
  final String provider;
  final bool developmentProvider;
  final CandleFreshness freshness;
  final String source;
  final DateTime? fetchedAt;
  final DateTime? cachedAt;
  final String? message;
  final MarketSnapshot? marketSnapshot;
  final String reconciliationStatus;
  final String reconciliationReason;

  bool get canRenderCandles {
    if (!available ||
        !complete ||
        candles.length < 2 ||
        candles.length != expectedCandleCount ||
        missingCandleCount != 0 ||
        gaps.isNotEmpty) {
      return false;
    }
    final seconds = switch (interval) {
      '15m' => 900,
      '30m' => 1800,
      '1h' => 3600,
      '4h' => 14400,
      '1d' => 86400,
      '1w' => 604800,
      _ => null,
    };
    if (seconds == null) return false;

    for (var index = 0; index < candles.length; index++) {
      final candle = candles[index];
      final open = double.tryParse(candle.open);
      final high = double.tryParse(candle.high);
      final low = double.tryParse(candle.low);
      final close = double.tryParse(candle.close);
      final volume = double.tryParse(candle.volume);
      if (open == null ||
          high == null ||
          low == null ||
          close == null ||
          volume == null ||
          !open.isFinite ||
          !high.isFinite ||
          !low.isFinite ||
          !close.isFinite ||
          !volume.isFinite ||
          high < open ||
          high < close ||
          low > open ||
          low > close ||
          volume < 0) {
        return false;
      }
      if (index > 0 &&
          candle.timestamp.difference(candles[index - 1].timestamp).inSeconds !=
              seconds) {
        return false;
      }
    }
    return true;
  }

  SignalCandleSeries asDeviceCache() {
    return SignalCandleSeries(
      candles: candles,
      interval: interval,
      lastPrice: lastPrice,
      lastPriceAt: lastPriceAt,
      available: available,
      complete: complete,
      expectedCandleCount: expectedCandleCount,
      missingCandleCount: missingCandleCount,
      gaps: gaps,
      provider: provider,
      developmentProvider: developmentProvider,
      freshness: CandleFreshness.stale,
      source: 'device_cache',
      fetchedAt: fetchedAt,
      cachedAt: cachedAt,
      message: complete
          ? 'Network unavailable. Showing the last complete cached candle range.'
          : 'Network unavailable. The cached candle range is incomplete and will not be charted.',
      marketSnapshot: marketSnapshot,
      reconciliationStatus: reconciliationStatus,
      reconciliationReason: reconciliationReason,
    );
  }
}

class Ticker {
  const Ticker({
    required this.marketSnapshot,
    required this.changePercent24h,
    this.volume24h,
  });

  final MarketSnapshot marketSnapshot;
  String get symbol => marketSnapshot.symbol;
  String get price => marketSnapshot.price;
  final String changePercent24h;
  DateTime get updatedAt => marketSnapshot.asOf;
  final String? volume24h;
}

class DailyBrief {
  const DailyBrief({
    required this.title,
    required this.summary,
    required this.marketState,
    required this.publishedAt,
  });

  final String title;
  final String summary;
  final MarketState marketState;
  final DateTime publishedAt;
}

class ClosedSignalOutcome {
  const ClosedSignalOutcome({
    required this.slug,
    required this.pairLabel,
    required this.direction,
    required this.marketType,
    required this.outcome,
    required this.closedAt,
    required this.normalizedReturn,
  });

  final String slug;
  final String pairLabel;
  final SignalDirection direction;
  /// Null means the published record has no trustworthy instrument market
  /// type. It must not be assigned to a market segment.
  final MarketType? marketType;
  final SignalOutcome outcome;
  final DateTime closedAt;
  final String normalizedReturn;
}

class MarketTypePerformanceSegment {
  const MarketTypePerformanceSegment({
    required this.rangeLabel,
    required this.rangeStart,
    required this.rangeEnd,
    required this.marketType,
    required this.totalPublished,
    required this.triggeredCount,
    required this.completedCount,
    required this.minimumCompletedSetups,
    required this.sufficientData,
    required this.wins,
    required this.losses,
    required this.ambiguousCount,
    required this.winRate,
    required this.averageReturn,
    required this.outcomeDistribution,
    required this.closedRecords,
    required this.methodologyVersion,
    required this.exclusionsNote,
  });

  final String rangeLabel;
  final DateTime? rangeStart;
  final DateTime rangeEnd;
  final MarketType marketType;
  final int totalPublished;
  final int triggeredCount;
  final int completedCount;
  final int minimumCompletedSetups;
  final bool sufficientData;
  final int wins;
  final int losses;
  final int ambiguousCount;
  final double? winRate;
  final double? averageReturn;
  final Map<SignalOutcome, int> outcomeDistribution;
  final List<ClosedSignalOutcome> closedRecords;
  final String methodologyVersion;
  final String exclusionsNote;
}

class PerformanceMetrics {
  const PerformanceMetrics({
    required this.rangeLabel,
    required this.triggeredCount,
    required this.completedCount,
    required this.totalPublished,
    required this.wins,
    required this.losses,
    required this.tp1HitRate,
    required this.tp1HitCount,
    required this.tp1Eligible,
    required this.averageReturn,
    required this.maxLosingStreak,
    required this.ambiguousCount,
    required this.outcomeDistribution,
    required this.targetHitRates,
    required this.closedRecords,
    required this.marketTypeSegments,
    required this.unclassifiedPublishedCount,
    required this.unclassifiedClosedCount,
    required this.methodologyVersion,
    required this.exclusionsNote,
    required this.financialDisclaimer,
  });

  final String rangeLabel;
  final int triggeredCount;
  final int completedCount;
  final int totalPublished;
  final int wins;
  final int losses;
  final double tp1HitRate;
  final int tp1HitCount;
  final int tp1Eligible;
  final double averageReturn;
  final int maxLosingStreak;
  final int ambiguousCount;
  final Map<SignalOutcome, int> outcomeDistribution;
  final Map<String, double> targetHitRates;
  final List<ClosedSignalOutcome> closedRecords;
  final List<MarketTypePerformanceSegment> marketTypeSegments;
  final int unclassifiedPublishedCount;
  final int unclassifiedClosedCount;

  List<ClosedSignalOutcome> get returnRecords => closedRecords
      .where((record) => record.normalizedReturn != '—')
      .toList(growable: false);

  List<ClosedSignalOutcome> get recentClosed =>
      closedRecords.take(5).toList(growable: false);
  final String methodologyVersion;
  final String exclusionsNote;
  final String financialDisclaimer;
}

class WatchlistItem {
  const WatchlistItem({
    required this.symbol,
    required this.pairLabel,
    required this.price,
    required this.changePercent24h,
    required this.updatedAt,
    this.volume24h,
    this.alertPrice,
    this.alertEnabled = false,
  });

  final String symbol;
  final String pairLabel;
  final String price;
  final String changePercent24h;
  final DateTime updatedAt;
  final String? volume24h;
  final String? alertPrice;
  final bool alertEnabled;

  WatchlistItem copyWith({
    String? alertPrice,
    bool? alertEnabled,
    Ticker? ticker,
  }) {
    return WatchlistItem(
      symbol: symbol,
      pairLabel: pairLabel,
      price: ticker?.price ?? price,
      changePercent24h: ticker?.changePercent24h ?? changePercent24h,
      updatedAt: ticker?.updatedAt ?? updatedAt,
      volume24h: ticker?.volume24h ?? volume24h,
      alertPrice: alertPrice ?? this.alertPrice,
      alertEnabled: alertEnabled ?? this.alertEnabled,
    );
  }
}

class HomeData {
  const HomeData({
    required this.serviceHealth,
    required this.serviceMessage,
    required this.marketState,
    required this.marketUpdatedAt,
    required this.tickers,
    required this.activeSignals,
    required this.dailyBrief,
    required this.recentOutcomes,
    required this.watchlistMovers,
    required this.marketData,
  });

  final ServiceHealth serviceHealth;
  final String serviceMessage;
  final MarketState marketState;
  final DateTime marketUpdatedAt;
  final List<Ticker> tickers;
  final List<SignalSummary> activeSignals;
  final DailyBrief dailyBrief;
  final List<ClosedSignalOutcome> recentOutcomes;
  final List<Ticker> watchlistMovers;
  final MarketDataState marketData;
}

class LegalContent {
  const LegalContent({
    required this.privacyPolicyUrl,
    required this.riskDisclosureUrl,
    required this.methodologyUrl,
    required this.supportUrl,
    required this.supportEmail,
    required this.financialDisclaimer,
  });

  final String privacyPolicyUrl;
  final String riskDisclosureUrl;
  final String methodologyUrl;
  final String supportUrl;
  final String supportEmail;
  final String financialDisclaimer;
}
