import 'package:intl/intl.dart';

final _utcFormatter = DateFormat('yyyy-MM-dd HH:mm');
final _localFormatter = DateFormat('MMM d, yyyy • HH:mm');

String formatUtcTimestamp(DateTime utc) {
  return '${_utcFormatter.format(utc.toUtc())} UTC';
}

String formatLocalTimestamp(DateTime utc) {
  return _localFormatter.format(utc.toLocal());
}

String formatRelativeAge(DateTime utc, {DateTime? reference}) {
  final now = (reference ?? DateTime.now().toUtc());
  final diff = now.difference(utc.toUtc());
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

String formatPercentWithCount(double rate, int count, int total) {
  final percent = (rate * 100).toStringAsFixed(0);
  return '$percent% ($count of $total triggered)';
}

String signedChangeLabel(String change) {
  final value = change.trim();
  if (value.startsWith('+') || value.startsWith('-')) return value;
  final parsed = double.tryParse(value);
  if (parsed == null) return value;
  return parsed >= 0 ? '+$value' : value;
}

/// Parse the number rather than looking for a leading '+'. Fixtures write
/// '+1.82' but the API sends '1.25' unsigned, so a prefix check rendered every
/// unsigned gain as a red loss.
bool isPositiveChange(String change) {
  final parsed = double.tryParse(change.trim().replaceFirst('+', ''));
  return parsed == null ? false : parsed >= 0;
}

String formatCompactVolume(String? rawVolume) {
  final value = double.tryParse(rawVolume ?? '');
  if (value == null) return 'Not available';
  if (value >= 1000000000) return '${(value / 1000000000).toStringAsFixed(2)}B';
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(2)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(2)}K';
  return value.toStringAsFixed(2);
}
