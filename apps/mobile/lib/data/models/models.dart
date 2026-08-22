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
  final MarketType marketType;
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
    required this.currentPrice,
    required this.priceUpdatedAt,
    required this.methodologyVersion,
    required this.originalEntryMin,
    required this.originalEntryMax,
    required this.originalStopLoss,
  });

  final SignalSummary summary;
  final List<SignalTarget> targets;
  final String rationale;
  final List<SignalEvent> events;
  final List<SignalRevision> revisions;
  final String currentPrice;
  final DateTime priceUpdatedAt;
  final String methodologyVersion;
  final String originalEntryMin;
  final String originalEntryMax;
  final String originalStopLoss;
}

class Ticker {
  const Ticker({
    required this.symbol,
    required this.price,
    required this.changePercent24h,
    required this.updatedAt,
    this.volume24h,
  });

  final String symbol;
  final String price;
  final String changePercent24h;
  final DateTime updatedAt;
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
  final MarketType marketType;
  final SignalOutcome outcome;
  final DateTime closedAt;
  final String normalizedReturn;
}

class PerformanceMetrics {
  const PerformanceMetrics({
    required this.rangeLabel,
    required this.triggeredCount,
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
    required this.methodologyVersion,
    required this.exclusionsNote,
  });

  final String rangeLabel;
  final int triggeredCount;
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

  List<ClosedSignalOutcome> get returnRecords => closedRecords
      .where((record) => record.normalizedReturn != '—')
      .toList(growable: false);

  List<ClosedSignalOutcome> get recentClosed =>
      closedRecords.take(5).toList(growable: false);
  final String methodologyVersion;
  final String exclusionsNote;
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
}

class LegalContent {
  const LegalContent({
    required this.privacyPolicyUrl,
    required this.riskDisclosureUrl,
    required this.methodologyUrl,
    required this.supportUrl,
    required this.supportEmail,
  });

  final String privacyPolicyUrl;
  final String riskDisclosureUrl;
  final String methodologyUrl;
  final String supportUrl;
  final String supportEmail;
}
