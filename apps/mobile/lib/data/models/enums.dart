enum MarketType {
  spot('SPOT', 'Spot'),
  futures('FUTURES', 'Futures');

  const MarketType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum SignalDirection {
  long('LONG', 'Long'),
  short('SHORT', 'Short');

  const SignalDirection(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum SignalStatus {
  published('PUBLISHED', 'Published'),
  entryTriggered('ENTRY_TRIGGERED', 'Entry triggered'),
  targetHit('TARGET_HIT', 'Target hit'),
  stopHit('STOP_HIT', 'Stop hit'),
  expired('EXPIRED', 'Expired'),
  cancelled('CANCELLED_BEFORE_ENTRY', 'Cancelled'),
  ambiguous('AMBIGUOUS', 'Ambiguous');

  const SignalStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isActive =>
      this == SignalStatus.published || this == SignalStatus.entryTriggered;

  bool get isClosed => !isActive;
}

enum RiskLevel {
  low('LOW', 'Low'),
  medium('MEDIUM', 'Medium'),
  high('HIGH', 'High');

  const RiskLevel(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum MarketState {
  bullish('Bullish', 'Trend bias is constructive with selective risk-on setups.'),
  neutral('Neutral', 'Mixed conditions; wait for clearer structure before sizing up.'),
  volatile('Volatile', 'Wide ranges and fast reversals; reduce size and respect stops.'),
  riskOff('Risk-off', 'Defensive posture; prioritize capital preservation.');

  const MarketState(this.label, this.summary);

  final String label;
  final String summary;
}

enum SignalEventType {
  published('PUBLISHED', 'Published'),
  entryTriggered('ENTRY_TRIGGERED', 'Entry triggered'),
  targetHit('TARGET_HIT', 'Target hit'),
  stopHit('STOP_HIT', 'Stop hit'),
  expired('EXPIRED', 'Expired'),
  cancelled('CANCELLED_BEFORE_ENTRY', 'Cancelled before entry'),
  correction('CORRECTION_PUBLISHED', 'Correction published'),
  manualOverride('MANUAL_OUTCOME_OVERRIDE', 'Manual outcome override'),
  ambiguous('AMBIGUOUS_CANDLE_DETECTED', 'Ambiguous candle detected');

  const SignalEventType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum ServiceHealth {
  healthy('Live'),
  delayed('Delayed'),
  stale('Stale'),
  offline('Offline');

  const ServiceHealth(this.label);

  final String label;
}

enum CandleFreshness {
  fresh('Fresh'),
  stale('Stale'),
  unavailable('Unavailable');

  const CandleFreshness(this.label);

  final String label;
}

enum SignalOutcome {
  win('Win'),
  loss('Loss'),
  expired('Expired'),
  cancelled('Cancelled'),
  notTriggered('Not triggered'),
  ambiguous('Ambiguous');

  const SignalOutcome(this.label);

  final String label;
}

enum FixtureScenario {
  normal('Normal data'),
  loading('Loading'),
  error('Error'),
  offline('Offline (cached)'),
  stale('Stale market data'),
  emptyActive('No active signals');

  const FixtureScenario(this.label);

  final String label;
}

enum FeedFilterStatus { active, closed, all }
