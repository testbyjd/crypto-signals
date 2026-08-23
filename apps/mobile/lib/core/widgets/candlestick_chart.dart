import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/enums.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'setup_chart.dart';

class ChartTimestampMarker {
  const ChartTimestampMarker({required this.label, required this.timestamp});

  final String label;
  final DateTime timestamp;
}

class CandlestickChart extends StatefulWidget {
  const CandlestickChart({
    super.key,
    required this.signal,
    required this.targets,
    required this.series,
    required this.timestampMarkers,
    this.height = 292,
  });

  final SignalSummary signal;
  final List<SignalTarget> targets;
  final SignalCandleSeries series;
  final List<ChartTimestampMarker> timestampMarkers;
  final double height;

  @override
  State<CandlestickChart> createState() => _CandlestickChartState();
}

class _CandlestickChartState extends State<CandlestickChart> {
  int _visibleCount = 48;
  int _windowStart = 0;
  int? _selectedIndex;
  double _gestureStartX = 0;
  int _gestureStartWindow = 0;
  int _gestureStartVisible = 48;

  @override
  void initState() {
    super.initState();
    _resetWindow();
  }

  @override
  void didUpdateWidget(covariant CandlestickChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldLast = oldWidget.series.candles.isEmpty
        ? null
        : oldWidget.series.candles.last.timestamp;
    final newLast = widget.series.candles.isEmpty
        ? null
        : widget.series.candles.last.timestamp;
    if (oldWidget.series.candles.length != widget.series.candles.length ||
        oldLast != newLast) {
      _resetWindow();
    }
  }

  void _resetWindow() {
    final length = widget.series.candles.length;
    _visibleCount = math.min(48, length);
    _windowStart = math.max(0, length - _visibleCount);
    _selectedIndex = length > 0 ? length - 1 : null;
  }

  @override
  Widget build(BuildContext context) {
    final candles = widget.series.candles;
    if (candles.length < 2) return const SizedBox.shrink();
    final windowEnd = math.min(candles.length, _windowStart + _visibleCount);
    final visible = candles.sublist(_windowStart, windowEnd);
    final selectedIndex = (_selectedIndex ?? windowEnd - 1)
        .clamp(_windowStart, windowEnd - 1)
        .toInt();
    final selected = candles[selectedIndex];
    final chartTextScaler = TextScaler.linear(
      math.min(MediaQuery.textScalerOf(context).scale(1), 1.25),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EntryZoneChartLabel(signal: widget.signal),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) {
                const left = 14.0;
                final right = constraints.maxWidth - 88;
                final fraction = ((details.localPosition.dx - left) /
                        math.max(1, right - left))
                    .clamp(0.0, 0.999999)
                    .toDouble();
                final localIndex = (fraction * visible.length).floor();
                setState(() => _selectedIndex = _windowStart + localIndex);
              },
              onScaleStart: (details) {
                _gestureStartX = details.localFocalPoint.dx;
                _gestureStartWindow = _windowStart;
                _gestureStartVisible = _visibleCount;
              },
              onScaleUpdate: (details) {
                if (details.pointerCount > 1) {
                  final minVisible = math.min(12, candles.length);
                  final maxVisible = math.min(100, candles.length);
                  final nextVisible = (_gestureStartVisible / details.scale)
                      .round()
                      .clamp(minVisible, maxVisible)
                      .toInt();
                  final anchor = (details.localFocalPoint.dx /
                          math.max(1, constraints.maxWidth))
                      .clamp(0.0, 1.0)
                      .toDouble();
                  final anchoredIndex =
                      _gestureStartWindow + anchor * _gestureStartVisible;
                  final nextStart = (anchoredIndex - anchor * nextVisible).round();
                  setState(() {
                    _visibleCount = nextVisible;
                    _windowStart = nextStart.clamp(
                      0,
                      math.max(0, candles.length - _visibleCount),
                    ).toInt();
                  });
                  return;
                }

                final delta = details.localFocalPoint.dx - _gestureStartX;
                final shift = (-delta /
                        math.max(1, constraints.maxWidth - 102) *
                        _gestureStartVisible)
                    .round();
                setState(() {
                  _windowStart = (_gestureStartWindow + shift).clamp(
                    0,
                    math.max(0, candles.length - _visibleCount),
                  ).toInt();
                });
              },
              child: Semantics(
                image: true,
                label: _semanticLabel(visible, selected),
                hint: 'Drag horizontally to move through time. Pinch to zoom. Tap a candle to inspect it.',
                child: SizedBox(
                  height: widget.height,
                  width: double.infinity,
                  child: CustomPaint(
                    // Keyed so tests can target the plot itself rather than
                    // any CustomPaint in the subtree.
                    key: const ValueKey('candlestick-plot'),
                    painter: _CandlestickPainter(
                      candles: visible,
                      signal: widget.signal,
                      targets: widget.targets,
                      lastPrice: widget.series.lastPrice ?? visible.last.close,
                      timestampMarkers: widget.timestampMarkers,
                      selectedTimestamp: selected.timestamp,
                      textScaler: chartTextScaler,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _SelectedCandle(candle: selected),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                '${_windowStart + 1}–$windowEnd of ${candles.length} · drag to inspect · pinch to zoom',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
              ),
            ),
            IconButton(
              tooltip: 'Earlier candles',
              visualDensity: VisualDensity.compact,
              onPressed: _windowStart == 0
                  ? null
                  : () => setState(() {
                        _windowStart = math.max(0, _windowStart - math.max(1, _visibleCount ~/ 2));
                        _selectedIndex = _windowStart + _visibleCount - 1;
                      }),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              tooltip: 'Later candles',
              visualDensity: VisualDensity.compact,
              onPressed: windowEnd >= candles.length
                  ? null
                  : () => setState(() {
                        _windowStart = math.min(
                          candles.length - _visibleCount,
                          _windowStart + math.max(1, _visibleCount ~/ 2),
                        );
                        _selectedIndex = _windowStart + _visibleCount - 1;
                      }),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ],
    );
  }

  String _semanticLabel(List<OhlcvCandle> visible, OhlcvCandle selected) {
    final targetText = widget.targets
        .map((target) => 'target ${target.sequence} ${target.price}')
        .join(', ');
    return '${widget.signal.instrument.pairLabel} candlestick chart, '
        '${visible.length} visible candles, entry ${widget.signal.entryZoneLabel}, '
        '$targetText, stop loss ${widget.signal.stopLoss}, '
        'selected ${formatLocalTimestamp(selected.timestamp)}, '
        'open ${selected.open}, high ${selected.high}, low ${selected.low}, close ${selected.close}, '
        'volume ${selected.volume}.';
  }
}

/// A reserved responsive lane keeps the entry label outside every painted
/// candle, axis, marker, and overlay. The lane grows with text scaling and
/// wraps long high-precision ranges instead of painting through the plot.
class EntryZoneChartLabel extends StatelessWidget {
  const EntryZoneChartLabel({super.key, required this.signal});

  final SignalSummary signal;

  @override
  Widget build(BuildContext context) {
    final alignRight = signal.direction == SignalDirection.short;
    return Semantics(
      label: 'Entry zone ${signal.entryZoneLabel}',
      child: Align(
        alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          key: const ValueKey('entry-zone-chart-label'),
          constraints: const BoxConstraints(maxWidth: 300),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.brandPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.brandTealBright.withValues(alpha: 0.55),
            ),
          ),
          child: Text(
            'ENTRY ${signal.entryMin}–${signal.entryMax}',
            softWrap: true,
            style: const TextStyle(
              color: AppColors.brandTealBright,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.25,
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedCandle extends StatelessWidget {
  const _SelectedCandle({required this.candle});

  final OhlcvCandle candle;

  @override
  Widget build(BuildContext context) {
    final rising = (parseDisplayPrice(candle.close) ?? 0) >=
        (parseDisplayPrice(candle.open) ?? 0);
    final direction = rising ? '▲ UP' : '▼ DOWN';
    final directionColor = rising ? AppColors.positive : AppColors.negative;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundRaised,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 5,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            direction,
            style: TextStyle(color: directionColor, fontSize: 10, fontWeight: FontWeight.w900),
          ),
          Text(formatLocalTimestamp(candle.timestamp), style: Theme.of(context).textTheme.bodySmall),
          Text('O ${candle.open}', style: Theme.of(context).textTheme.bodySmall),
          Text('H ${candle.high}', style: Theme.of(context).textTheme.bodySmall),
          Text('L ${candle.low}', style: Theme.of(context).textTheme.bodySmall),
          Text('C ${candle.close}', style: Theme.of(context).textTheme.bodySmall),
          Text('VOL ${formatCompactVolume(candle.volume)}', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _CandlestickPainter extends CustomPainter {
  _CandlestickPainter({
    required this.candles,
    required this.signal,
    required this.targets,
    required this.lastPrice,
    required this.timestampMarkers,
    required this.selectedTimestamp,
    required this.textScaler,
  });

  final List<OhlcvCandle> candles;
  final SignalSummary signal;
  final List<SignalTarget> targets;
  final String lastPrice;
  final List<ChartTimestampMarker> timestampMarkers;
  final DateTime selectedTimestamp;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF101D29), Color(0xFF09121B)],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(18)),
      background,
    );

    final priceChart = Rect.fromLTRB(14, 34, size.width - 88, size.height - 74);
    final volumeChart = Rect.fromLTRB(14, priceChart.bottom + 8, size.width - 88, size.height - 28);
    if (priceChart.width <= 1 || priceChart.height <= 1) return;

    final prices = <double>[];
    for (final candle in candles) {
      _addPrice(prices, candle.high);
      _addPrice(prices, candle.low);
    }
    _addPrice(prices, signal.entryMin);
    _addPrice(prices, signal.entryMax);
    _addPrice(prices, signal.stopLoss);
    _addPrice(prices, lastPrice);
    for (final target in targets) {
      _addPrice(prices, target.price);
    }
    if (prices.isEmpty) return;

    var minPrice = prices.reduce(math.min);
    var maxPrice = prices.reduce(math.max);
    final pricePadding = math.max((maxPrice - minPrice) * 0.08, maxPrice.abs() * 0.003);
    minPrice -= pricePadding;
    maxPrice += pricePadding;
    if (maxPrice == minPrice) maxPrice += 1;
    double yFor(double value) => priceChart.bottom -
        ((value - minPrice) / (maxPrice - minPrice)).clamp(0.0, 1.0).toDouble() *
            priceChart.height;

    final firstTime = candles.first.timestamp.millisecondsSinceEpoch;
    final lastTime = candles.last.timestamp.millisecondsSinceEpoch;
    final timeSpan = math.max(1, lastTime - firstTime);
    double xForTime(DateTime value) => priceChart.left +
        ((value.millisecondsSinceEpoch - firstTime) / timeSpan)
                .clamp(0.0, 1.0)
                .toDouble() *
            priceChart.width;

    _paintGrid(canvas, priceChart);
    _paintEntryZone(canvas, priceChart, yFor);
    _paintTimestampMarkers(canvas, priceChart, xForTime, firstTime, lastTime);
    _paintCandles(canvas, priceChart, volumeChart, xForTime, yFor);
    _paintSelected(canvas, priceChart, volumeChart, xForTime);
    _paintOverlays(canvas, size, priceChart, yFor);
    _paintAxes(canvas, priceChart, volumeChart, minPrice, maxPrice);
    _paintLegend(canvas);
  }

  void _paintGrid(Canvas canvas, Rect chart) {
    final paint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final y = chart.top + chart.height * index / 4;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), paint);
    }
    for (var index = 0; index <= 4; index++) {
      final x = chart.left + chart.width * index / 4;
      canvas.drawLine(Offset(x, chart.top), Offset(x, chart.bottom), paint);
    }
  }

  void _paintEntryZone(Canvas canvas, Rect chart, double Function(double) yFor) {
    final entryMin = parseDisplayPrice(signal.entryMin);
    final entryMax = parseDisplayPrice(signal.entryMax);
    if (entryMin == null || entryMax == null) return;
    final top = yFor(math.max(entryMin, entryMax));
    final bottom = yFor(math.min(entryMin, entryMax));
    final zone = Rect.fromLTRB(chart.left, top, chart.right, bottom);
    canvas.drawRect(zone, Paint()..color = AppColors.brandPrimary.withValues(alpha: 0.12));
    final boundary = Paint()
      ..color = AppColors.brandTealBright.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    canvas.drawLine(zone.topLeft, zone.topRight, boundary);
    canvas.drawLine(zone.bottomLeft, zone.bottomRight, boundary);
  }

  void _paintCandles(
    Canvas canvas,
    Rect priceChart,
    Rect volumeChart,
    double Function(DateTime) xForTime,
    double Function(double) yFor,
  ) {
    final slotWidth = priceChart.width / math.max(1, candles.length - 1);
    final bodyWidth = (slotWidth * 0.58).clamp(2.5, 11.0).toDouble();
    final volumes = candles
        .map((candle) => parseDisplayPrice(candle.volume) ?? 0.0)
        .toList();
    final maxVolume = math.max(1.0, volumes.reduce(math.max));

    for (var index = 0; index < candles.length; index++) {
      final candle = candles[index];
      final open = parseDisplayPrice(candle.open);
      final high = parseDisplayPrice(candle.high);
      final low = parseDisplayPrice(candle.low);
      final close = parseDisplayPrice(candle.close);
      if (open == null || high == null || low == null || close == null) continue;
      final rising = close >= open;
      final color = rising ? AppColors.positive : AppColors.negative;
      final x = xForTime(candle.timestamp);
      canvas.drawLine(
        Offset(x, yFor(high)),
        Offset(x, yFor(low)),
        Paint()
          ..color = color
          ..strokeWidth = 1.2,
      );
      final bodyTop = yFor(math.max(open, close));
      final bodyBottom = yFor(math.min(open, close));
      final body = Rect.fromLTRB(
        x - bodyWidth / 2,
        bodyTop,
        x + bodyWidth / 2,
        math.max(bodyTop + 1.5, bodyBottom),
      );
      canvas.drawRect(
        body,
        Paint()
          ..color = color.withValues(alpha: rising ? 0.38 : 0.9)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        body,
        Paint()
          ..color = color
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );

      final volumeHeight = volumeChart.height * (volumes[index] / maxVolume);
      canvas.drawRect(
        Rect.fromLTRB(
          x - bodyWidth / 2,
          volumeChart.bottom - volumeHeight,
          x + bodyWidth / 2,
          volumeChart.bottom,
        ),
        Paint()..color = color.withValues(alpha: 0.32),
      );
    }
  }

  void _paintOverlays(
    Canvas canvas,
    Size size,
    Rect chart,
    double Function(double) yFor,
  ) {
    final occupied = <double>[];
    for (final target in targets) {
      final price = parseDisplayPrice(target.price);
      if (price == null) continue;
      final y = yFor(price);
      _dashedLine(canvas, chart.left, chart.right, y, AppColors.positive);
      _paintPriceTag(
        canvas,
        size,
        'TP${target.sequence} ▲ ${target.price}',
        y,
        AppColors.positive,
        occupied,
        chart,
      );
    }

    final stop = parseDisplayPrice(signal.stopLoss);
    if (stop != null) {
      final y = yFor(stop);
      _dashedLine(canvas, chart.left, chart.right, y, AppColors.negative);
      _paintPriceTag(canvas, size, 'SL ▼ ${signal.stopLoss}', y, AppColors.negative, occupied, chart);
    }

    final last = parseDisplayPrice(lastPrice);
    if (last != null) {
      final y = yFor(last);
      canvas.drawLine(
        Offset(chart.left, y),
        Offset(chart.right, y),
        Paint()
          ..color = AppColors.currentPrice.withValues(alpha: 0.9)
          ..strokeWidth = 1,
      );
      _paintPriceTag(canvas, size, 'LAST • $lastPrice', y, AppColors.currentPrice, occupied, chart);
    }
  }

  void _paintPriceTag(
    Canvas canvas,
    Size size,
    String text,
    double lineY,
    Color color,
    List<double> occupied,
    Rect chart,
  ) {
    var labelY = lineY;
    while (occupied.any((value) => (value - labelY).abs() < 17)) {
      labelY += 17;
    }
    labelY = labelY.clamp(chart.top + 8, chart.bottom - 8).toDouble();
    occupied.add(labelY);
    final painter = _textPainter(text, color, fontSize: 8, weight: FontWeight.w900);
    painter.layout(maxWidth: 82);
    final left = size.width - painter.width - 4;
    final tag = RRect.fromRectAndRadius(
      Rect.fromLTWH(left - 4, labelY - painter.height / 2 - 3, painter.width + 8, painter.height + 6),
      const Radius.circular(5),
    );
    canvas.drawRRect(tag, Paint()..color = AppColors.backgroundRaised.withValues(alpha: 0.96));
    if ((labelY - lineY).abs() > 2) {
      canvas.drawLine(
        Offset(chart.right, lineY),
        Offset(left - 4, labelY),
        Paint()
          ..color = color.withValues(alpha: 0.65)
          ..strokeWidth = 1,
      );
    }
    painter.paint(canvas, Offset(left, labelY - painter.height / 2));
  }

  void _paintTimestampMarkers(
    Canvas canvas,
    Rect chart,
    double Function(DateTime) xForTime,
    int firstTime,
    int lastTime,
  ) {
    var visibleIndex = 0;
    for (final marker in timestampMarkers) {
      final time = marker.timestamp.millisecondsSinceEpoch;
      if (time < firstTime || time > lastTime) continue;
      final x = xForTime(marker.timestamp);
      _verticalDashedLine(canvas, x, chart.top, chart.bottom, AppColors.info);
      final painter = _textPainter(marker.label, AppColors.info, fontSize: 7, weight: FontWeight.w900)
        ..layout(maxWidth: 70);
      final left = (x - painter.width / 2)
          .clamp(chart.left, chart.right - painter.width)
          .toDouble();
      final top = 4.0 + (visibleIndex % 2) * 13;
      painter.paint(canvas, Offset(left, top));
      visibleIndex++;
    }
  }

  void _paintSelected(
    Canvas canvas,
    Rect priceChart,
    Rect volumeChart,
    double Function(DateTime) xForTime,
  ) {
    final x = xForTime(selectedTimestamp);
    _verticalDashedLine(
      canvas,
      x,
      priceChart.top,
      volumeChart.bottom,
      AppColors.currentPrice.withValues(alpha: 0.8),
    );
  }

  void _paintAxes(
    Canvas canvas,
    Rect priceChart,
    Rect volumeChart,
    double minPrice,
    double maxPrice,
  ) {
    for (var index = 0; index <= 4; index++) {
      final value = maxPrice - (maxPrice - minPrice) * index / 4;
      final y = priceChart.top + priceChart.height * index / 4;
      _paintText(
        canvas,
        _compactPrice(value),
        Offset(priceChart.right + 5, y - 5),
        AppColors.textMuted,
        fontSize: 7,
      );
    }
    _paintText(canvas, 'VOL', Offset(volumeChart.left, volumeChart.top), AppColors.textMuted, fontSize: 7);

    final indices = <int>{0, candles.length ~/ 2, candles.length - 1}.toList()..sort();
    for (final index in indices) {
      final candle = candles[index];
      final x = priceChart.left + priceChart.width * index / math.max(1, candles.length - 1);
      final label = _shortTimestamp(candle.timestamp);
      final painter = _textPainter(label, AppColors.textMuted, fontSize: 7)..layout();
      final left = (x - painter.width / 2)
          .clamp(0.0, priceChart.right - painter.width)
          .toDouble();
      painter.paint(canvas, Offset(left, volumeChart.bottom + 5));
    }
  }

  void _paintLegend(Canvas canvas) {
    _paintText(canvas, '▲ UP', const Offset(12, 9), AppColors.positive, fontSize: 7, weight: FontWeight.w900);
    _paintText(canvas, '▼ DOWN', const Offset(55, 9), AppColors.negative, fontSize: 7, weight: FontWeight.w900);
  }

  void _dashedLine(Canvas canvas, double start, double end, double y, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..strokeWidth = 1.1;
    for (var x = start; x < end; x += 11) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 6, end), y), paint);
    }
  }

  void _verticalDashedLine(Canvas canvas, double x, double start, double end, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var y = start; y < end; y += 9) {
      canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 5, end)), paint);
    }
  }

  void _addPrice(List<double> prices, String raw) {
    final value = parseDisplayPrice(raw);
    if (value != null) prices.add(value);
  }

  String _compactPrice(double value) {
    if (value.abs() >= 1000) return value.toStringAsFixed(0);
    if (value.abs() >= 10) return value.toStringAsFixed(1);
    return value.toStringAsFixed(2);
  }

  String _shortTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$month/$day $hour:$minute';
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color, {
    double fontSize = 8,
    FontWeight weight = FontWeight.w600,
  }) {
    final painter = _textPainter(text, color, fontSize: fontSize, weight: weight)..layout();
    painter.paint(canvas, offset);
  }

  TextPainter _textPainter(
    String text,
    Color color, {
    required double fontSize,
    FontWeight weight = FontWeight.w600,
  }) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
      ellipsis: '…',
    );
  }

  @override
  bool shouldRepaint(covariant _CandlestickPainter oldDelegate) {
    return oldDelegate.candles != candles ||
        oldDelegate.signal != signal ||
        oldDelegate.targets != targets ||
        oldDelegate.lastPrice != lastPrice ||
        oldDelegate.timestampMarkers != timestampMarkers ||
        oldDelegate.selectedTimestamp != selectedTimestamp ||
        oldDelegate.textScaler != textScaler;
  }
}
