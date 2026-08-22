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
  if (change.startsWith('+') || change.startsWith('-')) return change;
  return change;
}

bool isPositiveChange(String change) => change.trim().startsWith('+');
