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
    assert(outcomes.isNotEmpty, 'Use PerformanceCurveEmptyState without return records.');
    final ordered = [...outcomes]
      ..sort((left, right) => left.closedAt.compareTo(right.closedAt));
    final values = <double>[0];
    var cumulative = 0.0;
    for (final outcome in ordered) {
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

class PerformanceCurveEmptyState extends StatelessWidget {
  const PerformanceCurveEmptyState({super.key, this.height = 156});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Performance curve unavailable because this range has no closed return records.',
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.backgroundRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.show_chart_rounded,
                  color: AppColors.textMuted,
                  size: 30,
                ),
                const SizedBox(height: 8),
                Text(
                  'NO CLOSED RETURN RECORDS',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'The curve will begin after a triggered setup closes with a calculated return.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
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
          Container(
            height: 36,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.surfaceInteractive,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                if (wins > 0)
                  Expanded(
                    flex: wins,
                    child: _OutcomeSegment(
                      label: 'W',
                      count: wins,
                      color: AppColors.positive,
                    ),
                  ),
                if (losses > 0)
                  Expanded(
                    flex: losses,
                    child: _OutcomeSegment(
                      label: 'L',
                      count: losses,
                      color: AppColors.negative,
                    ),
                  ),
                if (ambiguous > 0)
                  Expanded(
                    flex: ambiguous,
                    child: _OutcomeSegment(
                      label: '?',
                      count: ambiguous,
                      color: AppColors.caution,
                    ),
                  ),
                if (rawTotal == 0)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'NO DECIDED OUTCOMES',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Three legends in a fixed Row overflowed at large text sizes; the
          // ambiguous count is a required disclosure and must not be clipped.
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _Legend(label: 'WIN', value: wins, color: AppColors.positive, total: total),
              _Legend(label: 'LOSS', value: losses, color: AppColors.negative, total: total),
              _Legend(label: 'AMBIG.', value: ambiguous, color: AppColors.caution, total: total),
            ],
          ),
        ],
      ),
    );
  }
}

class _OutcomeSegment extends StatelessWidget {
  const _OutcomeSegment({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Center(
        child: Text(
          '$label $count',
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: const TextStyle(
            color: AppColors.background,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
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
    // Sizes to its content so it can sit in a Wrap and move to the next line
    // at large text sizes instead of being clipped.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label $value · ${(value / total * 100).round()}%',
              maxLines: 1,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
      ],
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
