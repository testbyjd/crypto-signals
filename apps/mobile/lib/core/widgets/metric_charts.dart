import 'package:flutter/material.dart';

import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import 'setup_chart.dart';

class ChangeTrend extends StatelessWidget {
  const ChangeTrend({
    super.key,
    required this.change,
    required this.symbol,
    this.width = 86,
    this.height = 34,
  });

  final String change;
  final String symbol;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final value = parseDisplayPrice(change) ?? 0;
    final direction = value > 0
        ? 1
        : value < 0
            ? -1
            : 0;
    return Semantics(
      label: '$symbol 24 hour change direction ${direction > 0 ? 'up' : direction < 0 ? 'down' : 'flat'}',
      child: CustomPaint(
        size: Size(width, height),
        painter: _ChangeTrendPainter(direction: direction),
      ),
    );
  }
}

class PerformanceCurve extends StatelessWidget {
  const PerformanceCurve({super.key, required this.outcomes, this.height = 156});

  final List<ClosedSignalOutcome> outcomes;
  final double height;

  @override
  Widget build(BuildContext context) {
    final values = <double>[0];
    var cumulative = 0.0;
    for (final outcome in outcomes.reversed) {
      cumulative += parseDisplayPrice(outcome.normalizedReturn) ?? 0;
      values.add(cumulative);
    }
    final end = values.last;
    final endLabel = end > 0
        ? 'plus ${end.abs().toStringAsFixed(1)}'
        : end < 0
            ? 'minus ${end.abs().toStringAsFixed(1)}'
            : 'flat at 0.0';
    return Semantics(
      image: true,
      label: 'Recent normalized return curve from ${outcomes.length} closed signals, ending at '
          '$endLabel percent.',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _PerformanceCurvePainter(values)),
      ),
    );
  }
}

class OutcomeBar extends StatelessWidget {
  const OutcomeBar({
    super.key,
    required this.wins,
    required this.losses,
    required this.ambiguous,
  });

  final int wins;
  final int losses;
  final int ambiguous;

  @override
  Widget build(BuildContext context) {
    final rawTotal = wins + losses + ambiguous;
    final total = rawTotal > 0 ? rawTotal : 1;
    return Semantics(
      label: 'Outcome distribution: $wins wins, $losses losses, $ambiguous ambiguous',
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (wins > 0)
                    Expanded(
                      flex: wins,
                      child: const ColoredBox(color: AppColors.positive),
                    ),
                  if (losses > 0)
                    Expanded(
                      flex: losses,
                      child: const ColoredBox(color: AppColors.negative),
                    ),
                  if (ambiguous > 0)
                    Expanded(
                      flex: ambiguous,
                      child: const ColoredBox(color: AppColors.caution),
                    ),
                  if (wins + losses + ambiguous == 0)
                    const Expanded(child: ColoredBox(color: AppColors.surfaceInteractive)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Legend(label: 'WIN', value: wins, color: AppColors.positive, total: total),
              const SizedBox(width: 16),
              _Legend(label: 'LOSS', value: losses, color: AppColors.negative, total: total),
              const SizedBox(width: 16),
              _Legend(label: 'AMBIG.', value: ambiguous, color: AppColors.caution, total: total),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.value, required this.color, required this.total});

  final String label;
  final int value;
  final Color color;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$label $value · ${(value / total * 100).round()}%',
              maxLines: 1,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeTrendPainter extends CustomPainter {
  _ChangeTrendPainter({required this.direction});
  final int direction;

  @override
  void paint(Canvas canvas, Size size) {
    final color = direction > 0
        ? AppColors.positive
        : direction < 0
            ? AppColors.negative
            : AppColors.textSecondary;
    final points = direction > 0
        ? [0.78, 0.62, 0.68, 0.44, 0.51, 0.25]
        : direction < 0
            ? [0.26, 0.42, 0.36, 0.61, 0.55, 0.78]
            : [0.52, 0.49, 0.51, 0.50, 0.48, 0.50];
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final point = Offset(size.width * i / (points.length - 1), size.height * points[i]);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ChangeTrendPainter oldDelegate) => oldDelegate.direction != direction;
}

class _PerformanceCurvePainter extends CustomPainter {
  _PerformanceCurvePainter(this.values);
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      Paint()..color = AppColors.backgroundRaised,
    );
    final chart = Rect.fromLTRB(12, 12, size.width - 12, size.height - 16);
    final rawMin = values.reduce((a, b) => a < b ? a : b);
    final rawMax = values.reduce((a, b) => a > b ? a : b);
    final minValue = rawMin < 0 ? rawMin : 0.0;
    final maxValue = rawMax > 0 ? rawMax : 0.0;
    final rawSpread = maxValue - minValue;
    final spread = rawSpread > 0 ? rawSpread : 1.0;
    double yFor(double value) => chart.bottom - (value - minValue) / spread * chart.height;
    final grid = Paint()
      ..color = AppColors.border.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = chart.top + chart.height * i / 3;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), grid);
    }
    final zeroY = yFor(0);
    canvas.drawLine(
      Offset(chart.left, zeroY),
      Offset(chart.right, zeroY),
      Paint()..color = AppColors.textMuted.withValues(alpha: 0.6),
    );
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1 ? chart.left : chart.left + chart.width * i / (values.length - 1);
      final point = Offset(x, yFor(values[i]));
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    final color = values.last > values.first
        ? AppColors.positive
        : values.last < values.first
            ? AppColors.negative
            : AppColors.textSecondary;
    final fill = Path.from(path)
      ..lineTo(chart.right, chart.bottom)
      ..lineTo(chart.left, chart.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
        ).createShader(chart),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PerformanceCurvePainter oldDelegate) => oldDelegate.values != values;
}
