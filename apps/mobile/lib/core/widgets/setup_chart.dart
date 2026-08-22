import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/models.dart';
import '../theme/app_theme.dart';

class SetupChart extends StatelessWidget {
  const SetupChart({
    super.key,
    required this.signal,
    required this.targets,
    required this.currentPrice,
    this.observedPrices = const [],
    this.height = 300,
    this.compact = false,
    this.priceMarkerLabel = 'NOW',
  });

  final SignalSummary signal;
  final List<SignalTarget> targets;
  final String currentPrice;
  final List<String> observedPrices;
  final double height;
  final bool compact;
  final String priceMarkerLabel;

  @override
  Widget build(BuildContext context) {
    final targetLabels = targets.isEmpty
        ? signal.nearestTarget
        : targets.map((target) => 'TP${target.sequence} ${target.price}').join(', ');
    final markerDescription = priceMarkerLabel == 'LAST' ? 'Last recorded price' : 'Current price';
    final summary = '${signal.instrument.pairLabel} setup price chart. '
        'Entry ${signal.entryZoneLabel}. $targetLabels. '
        'Stop loss ${signal.stopLoss}. $markerDescription $currentPrice.';

    return Semantics(
      image: true,
      label: summary,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _SetupChartPainter(
            signal: signal,
            targets: targets,
            currentPrice: currentPrice,
            observedPrices: observedPrices,
            compact: compact,
            priceMarkerLabel: priceMarkerLabel,
          ),
        ),
      ),
    );
  }
}

class SetupProgress extends StatelessWidget {
  const SetupProgress({super.key, required this.signal});

  final SignalSummary signal;

  @override
  Widget build(BuildContext context) {
    final progress = signal.progressPercent.clamp(0.0, 1.0).toDouble();
    return Semantics(
      label: 'Setup progress ${(progress * 100).round()} percent, ${signal.status.label}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Both labels grow with the user's text size, so they have to share
          // the row instead of a Spacer forcing them past the card edge.
          Row(
            children: [
              const Flexible(
                child: Text(
                  'SETUP PROGRESS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  signal.status.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceInteractive,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  Container(
                    height: 7,
                    width: constraints.maxWidth * progress,
                    decoration: BoxDecoration(
                      gradient: AppGradients.brand,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

double? parseDisplayPrice(String value) {
  return double.tryParse(value.replaceAll(',', '').replaceAll('%', '').trim());
}

double setupRiskReward(SignalSummary signal, List<SignalTarget> targets) {
  final entryMin = parseDisplayPrice(signal.entryMin) ?? 0;
  final entryMax = parseDisplayPrice(signal.entryMax) ?? entryMin;
  final entry = (entryMin + entryMax) / 2;
  final stop = parseDisplayPrice(signal.stopLoss) ?? entry;
  final target = targets.isEmpty
      ? (parseDisplayPrice(signal.nearestTarget) ?? entry)
      : (parseDisplayPrice(targets.first.price) ?? entry);
  final risk = (entry - stop).abs();
  if (risk == 0) return 0;
  return (target - entry).abs() / risk;
}

double setupPotentialPercent({
  required SignalSummary signal,
  required String price,
}) {
  final entryMin = parseDisplayPrice(signal.entryMin) ?? 0;
  final entryMax = parseDisplayPrice(signal.entryMax) ?? entryMin;
  final entry = (entryMin + entryMax) / 2;
  final value = parseDisplayPrice(price) ?? entry;
  if (entry == 0) return 0;
  return ((value - entry).abs() / entry) * 100;
}

class _SetupChartPainter extends CustomPainter {
  _SetupChartPainter({
    required this.signal,
    required this.targets,
    required this.currentPrice,
    required this.observedPrices,
    required this.compact,
    required this.priceMarkerLabel,
  });

  final SignalSummary signal;
  final List<SignalTarget> targets;
  final String currentPrice;
  final List<String> observedPrices;
  final bool compact;
  final String priceMarkerLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF101D29), Color(0xFF09121B)],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(18)), background);

    final chart = Rect.fromLTRB(14, 15, size.width - (compact ? 46 : 66), size.height - 18);
    final allTargets = targets.isEmpty
        ? [SignalTarget(sequence: 1, price: signal.nearestTarget)]
        : targets;
    final values = <double>[];
    void addPrice(String raw) {
      final value = parseDisplayPrice(raw);
      if (value != null) values.add(value);
    }
    addPrice(signal.entryMin);
    addPrice(signal.entryMax);
    addPrice(signal.stopLoss);
    addPrice(currentPrice);
    for (final target in allTargets) {
      addPrice(target.price);
    }
    for (final value in observedPrices) {
      addPrice(value);
    }
    if (values.isEmpty) return;

    var minValue = values.reduce((a, b) => a < b ? a : b);
    var maxValue = values.reduce((a, b) => a > b ? a : b);
    final padding = math.max((maxValue - minValue) * 0.12, maxValue.abs() * 0.008);
    minValue -= padding;
    maxValue += padding;
    if (maxValue == minValue) maxValue += 1;
    double yFor(double value) => chart.bottom -
        ((value - minValue) / (maxValue - minValue)).clamp(0.0, 1.0).toDouble() *
            chart.height;

    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = chart.top + chart.height * i / 4;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }
    for (var i = 0; i <= 5; i++) {
      final x = chart.left + chart.width * i / 5;
      canvas.drawLine(Offset(x, chart.top), Offset(x, chart.bottom), gridPaint);
    }

    final entryMin = parseDisplayPrice(signal.entryMin) ?? minValue;
    final entryMax = parseDisplayPrice(signal.entryMax) ?? entryMin;
    final entryTop = yFor(math.max(entryMin, entryMax));
    final entryBottom = yFor(math.min(entryMin, entryMax));
    final entryRect = Rect.fromLTRB(chart.left, entryTop, chart.right, entryBottom);
    canvas.drawRect(
      entryRect,
      Paint()..color = AppColors.brandPrimary.withValues(alpha: 0.13),
    );
    canvas.drawLine(
      Offset(chart.left, entryTop),
      Offset(chart.right, entryTop),
      Paint()..color = AppColors.brandPrimary.withValues(alpha: 0.7),
    );
    canvas.drawLine(
      Offset(chart.left, entryBottom),
      Offset(chart.right, entryBottom),
      Paint()..color = AppColors.brandPrimary.withValues(alpha: 0.7),
    );
    _paintLabel(canvas, 'ENTRY', chart.left + 5, entryTop + 3, AppColors.brandTealBright);

    for (final target in allTargets) {
      final value = parseDisplayPrice(target.price);
      if (value == null) continue;
      final y = yFor(value);
      _dashedLine(canvas, chart.left, chart.right, y, AppColors.positive);
      _paintPriceTag(canvas, 'TP${target.sequence}', target.price, y, AppColors.positive, size.width);
    }

    final stop = parseDisplayPrice(signal.stopLoss);
    if (stop != null) {
      final y = yFor(stop);
      _dashedLine(canvas, chart.left, chart.right, y, AppColors.negative);
      _paintPriceTag(canvas, 'SL', signal.stopLoss, y, AppColors.negative, size.width);
    }

    final observed = <double>[];
    for (final raw in observedPrices) {
      final value = parseDisplayPrice(raw);
      if (value != null) observed.add(value);
    }
    final parsedCurrent = parseDisplayPrice(currentPrice);
    if (parsedCurrent != null) observed.add(parsedCurrent);
    if (observed.length > 1) {
      final path = Path();
      for (var i = 0; i < observed.length; i++) {
        final x = chart.left + chart.width * i / (observed.length - 1);
        final point = Offset(x, yFor(observed[i]));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.brandMagentaBright
          ..strokeWidth = compact ? 2 : 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final current = parseDisplayPrice(currentPrice);
    if (current != null) {
      final y = yFor(current);
      canvas.drawLine(
        Offset(chart.left, y),
        Offset(chart.right, y),
        Paint()
          ..color = AppColors.currentPrice.withValues(alpha: 0.75)
          ..strokeWidth = 1,
      );
      final point = Offset(chart.right, y);
      canvas.drawCircle(point, compact ? 4 : 5, Paint()..color = AppColors.brandMagentaBright);
      canvas.drawCircle(
        point,
        compact ? 7 : 9,
        Paint()
          ..color = AppColors.brandMagentaBright.withValues(alpha: 0.18)
          ..style = PaintingStyle.fill,
      );
      _paintPriceTag(
        canvas,
        priceMarkerLabel,
        currentPrice,
        y,
        AppColors.currentPrice,
        size.width,
      );
    }
  }

  void _dashedLine(Canvas canvas, double start, double end, double y, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = 1.2;
    var x = start;
    while (x < end) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 7, end), y), paint);
      x += 12;
    }
  }

  void _paintPriceTag(
    Canvas canvas,
    String label,
    String price,
    double y,
    Color color,
    double width,
  ) {
    final text = compact ? label : '$label  $price';
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: compact ? 8 : 9, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final left = width - painter.width - 7;
    final tag = RRect.fromRectAndRadius(
      Rect.fromLTWH(left - 4, y - painter.height / 2 - 3, painter.width + 8, painter.height + 6),
      const Radius.circular(5),
    );
    canvas.drawRRect(tag, Paint()..color = AppColors.backgroundRaised.withValues(alpha: 0.94));
    painter.paint(canvas, Offset(left, y - painter.height / 2));
  }

  void _paintLabel(Canvas canvas, String text, double x, double y, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: compact ? 8 : 9, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant _SetupChartPainter oldDelegate) {
    return oldDelegate.signal != signal ||
        oldDelegate.targets != targets ||
        oldDelegate.currentPrice != currentPrice ||
        oldDelegate.observedPrices != observedPrices ||
        oldDelegate.compact != compact ||
        oldDelegate.priceMarkerLabel != priceMarkerLabel;
  }
}
