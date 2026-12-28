import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class ChartPoint {
  final DateTime date;
  final double primaryValue;
  final double? secondaryValue;
  final double? extraValue;
  final String tooltipText;
  final int sampleCount;
  final bool isMonthlyAggregate;

  const ChartPoint({
    required this.date,
    required this.primaryValue,
    this.secondaryValue,
    this.extraValue,
    required this.tooltipText,
    this.sampleCount = 1,
    this.isMonthlyAggregate = false,
  });

  bool get isAggregated => sampleCount > 1;
}

typedef AggregatedTooltipBuilder = String Function(
  double avgPrimary,
  double? avgSecondary,
  double? avgExtra,
  int count,
);

class HealthTrendChart extends StatefulWidget {
  final List<ChartPoint> allPoints;
  final ChartRange range;
  final ValueChanged<ChartRange> onRangeChanged;
  final double? normalMin;
  final double? normalMax;
  final double minYFloor;
  final double maxYCeil;
  final Color primaryColor;
  final Color? secondaryColor;
  final String primaryLabel;
  final String? secondaryLabel;
  final String unit;
  final int valueDecimals;
  final AggregatedTooltipBuilder? aggregatedTooltipBuilder;

  const HealthTrendChart({
    super.key,
    required this.allPoints,
    required this.range,
    required this.onRangeChanged,
    this.normalMin,
    this.normalMax,
    required this.minYFloor,
    required this.maxYCeil,
    this.primaryColor = AppColors.primary,
    this.secondaryColor,
    required this.primaryLabel,
    this.secondaryLabel,
    required this.unit,
    this.valueDecimals = 0,
    this.aggregatedTooltipBuilder,
  });

  /// Filters points to [range] and aggregates:
  /// - [ChartRange.day]: keeps individual points with exact timestamps
  /// - [ChartRange.week] & [ChartRange.month]: averages multiple points on the same calendar day
  /// - [ChartRange.year]: averages multiple points within the same calendar month
  static List<ChartPoint> aggregatePoints({
    required List<ChartPoint> allPoints,
    required ChartRange range,
    DateTime? now,
    String primaryLabel = '',
    String? secondaryLabel,
    String unit = '',
    int valueDecimals = 0,
    AggregatedTooltipBuilder? aggregatedTooltipBuilder,
  }) {
    final refNow = now ?? DateTime.now();
    final todayStart = DateTime(refNow.year, refNow.month, refNow.day);
    final cutoff = switch (range) {
      ChartRange.day => refNow.subtract(const Duration(days: 1)),
      ChartRange.week => todayStart.subtract(const Duration(days: 6)),
      ChartRange.month => todayStart.subtract(const Duration(days: 29)),
      ChartRange.year => DateTime(refNow.year, refNow.month - 11, 1),
    };

    final sorted = allPoints
        .where((p) => !p.date.isBefore(cutoff))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (range == ChartRange.day || sorted.isEmpty) {
      return sorted;
    }

    final isMonthly = range == ChartRange.year;
    final buckets = <String, List<ChartPoint>>{};
    for (final pt in sorted) {
      final key = isMonthly
          ? '${pt.date.year}-${pt.date.month}'
          : '${pt.date.year}-${pt.date.month}-${pt.date.day}';
      buckets.putIfAbsent(key, () => []).add(pt);
    }

    String fmtNum(double v) {
      if (valueDecimals <= 0) return v.round().toString();
      return v.toStringAsFixed(valueDecimals);
    }

    final result = <ChartPoint>[];
    for (final group in buckets.values) {
      if (group.length == 1) {
        result.add(group.first);
        continue;
      }

      final count = group.length;
      final avgPrimary =
          group.fold<double>(0.0, (sum, p) => sum + p.primaryValue) / count;

      final secValues = group
          .where((p) => p.secondaryValue != null)
          .map((p) => p.secondaryValue!)
          .toList();
      final avgSecondary = secValues.isEmpty
          ? null
          : secValues.fold<double>(0.0, (s, v) => s + v) / secValues.length;

      final extraValues = group
          .where((p) => p.extraValue != null)
          .map((p) => p.extraValue!)
          .toList();
      final avgExtra = extraValues.isEmpty
          ? null
          : extraValues.fold<double>(0.0, (s, v) => s + v) / extraValues.length;

      final firstDate = group.first.date;
      final repDate = isMonthly
          ? DateTime(firstDate.year, firstDate.month, 1)
          : DateTime(firstDate.year, firstDate.month, firstDate.day, 12);

      final String tooltip;
      if (aggregatedTooltipBuilder != null) {
        tooltip = aggregatedTooltipBuilder(
          avgPrimary,
          avgSecondary,
          avgExtra,
          count,
        );
      } else if (avgSecondary != null && secondaryLabel != null) {
        if (unit == 'mmHg') {
          tooltip =
              '${fmtNum(avgPrimary)}/${fmtNum(avgSecondary)} $unit (Rata-rata ${count}x)';
        } else {
          tooltip =
              '$primaryLabel ${fmtNum(avgPrimary)} • $secondaryLabel ${fmtNum(avgSecondary)} $unit (Rata-rata ${count}x)';
        }
      } else {
        final prefix = primaryLabel.isNotEmpty ? '$primaryLabel ' : '';
        final suffix = unit.isNotEmpty ? ' $unit' : '';
        tooltip = '$prefix${fmtNum(avgPrimary)}$suffix (Rata-rata ${count}x)';
      }

      result.add(
        ChartPoint(
          date: repDate,
          primaryValue: avgPrimary,
          secondaryValue: avgSecondary,
          extraValue: avgExtra,
          tooltipText: tooltip,
          sampleCount: count,
          isMonthlyAggregate: isMonthly,
        ),
      );
    }
    return result;
  }

  @override
  State<HealthTrendChart> createState() => _HealthTrendChartState();
}

class _HealthTrendChartState extends State<HealthTrendChart> {
  int? _selectedIndex;

  List<ChartPoint> get _filteredPoints {
    return HealthTrendChart.aggregatePoints(
      allPoints: widget.allPoints,
      range: widget.range,
      primaryLabel: widget.primaryLabel,
      secondaryLabel: widget.secondaryLabel,
      unit: widget.unit,
      valueDecimals: widget.valueDecimals,
      aggregatedTooltipBuilder: widget.aggregatedTooltipBuilder,
    );
  }

  @override
  void didUpdateWidget(covariant HealthTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.range != widget.range ||
        oldWidget.allPoints.length != widget.allPoints.length) {
      _selectedIndex = null;
    }
  }

  String _formatTooltipDate(ChartPoint pt) {
    if (pt.isAggregated) {
      if (pt.isMonthlyAggregate) {
        return DateFormat('MMM yyyy').format(pt.date);
      }
      return DateFormat('d MMM yyyy').format(pt.date);
    }
    return DateFormat('d MMM yyyy, HH:mm').format(pt.date);
  }

  void _stepSelection(int delta, List<ChartPoint> points, int currentIdx) {
    if (points.length <= 1) return;
    final next = (currentIdx + delta).clamp(0, points.length - 1);
    if (next != currentIdx) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final points = _filteredPoints;
    final activeIdx = points.isEmpty
        ? null
        : (_selectedIndex != null && _selectedIndex! < points.length
            ? _selectedIndex!
            : points.length - 1);

    // Earth-tone chart primary line (keeps Action Blue exclusive to CTAs)
    final primaryCol = widget.primaryColor == AppColors.primary
        ? (cs.isDark ? const Color(0xFF8AB594) : AppColors.forest)
        : cs.statusFg(widget.primaryColor);
    final secondaryCol = widget.secondaryColor != null
        ? (widget.secondaryColor == AppColors.teal
            ? (cs.isDark ? const Color(0xFFD9B26F) : AppColors.ochre)
            : cs.statusFg(widget.secondaryColor!))
        : null;

    final rangeIdx = ChartRange.values.indexOf(widget.range);
    final rangeCount = ChartRange.values.length;
    final pillAlignX =
        rangeCount <= 1 ? 0.0 : -1.0 + (2.0 * rangeIdx / (rangeCount - 1));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.secondaryLabel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _LegendDot(color: primaryCol, label: widget.primaryLabel),
                const SizedBox(width: 14),
                _LegendDot(
                  color: secondaryCol ?? AppColors.ochre,
                  label: widget.secondaryLabel!,
                ),
              ],
            ),
          ),
        // Gentler Streak-inspired floating readout pill with accessible steppers
        if (activeIdx != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: cs.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.border, width: cs.borderWidth),
              ),
              child: Row(
                children: [
                  if (points.length > 1)
                    _StepButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Titik sebelumnya',
                      enabled: activeIdx > 0,
                      onTap: () => _stepSelection(-1, points, activeIdx),
                    ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: AppMotion.duration(context, AppMotion.fast),
                      child: Row(
                        key: ValueKey('${activeIdx}_${points[activeIdx].tooltipText}'),
                        children: [
                          Icon(Icons.circle, size: 8, color: primaryCol),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              points[activeIdx].tooltipText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: cs.textPrimary,
                                fontFeatures: AppText.tabular,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatTooltipDate(points[activeIdx]),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.textSecondary,
                              fontFeatures: AppText.tabular,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (points.length > 1)
                    _StepButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Titik berikutnya',
                      enabled: activeIdx < points.length - 1,
                      onTap: () => _stepSelection(1, points, activeIdx),
                    ),
                ],
              ),
            ),
          ),
        SizedBox(
          height: 225,
          child: points.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.show_chart_rounded,
                        size: 36,
                        color: cs.textMuted.withValues(alpha: 0.65),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Belum ada data pada rentang ${widget.range.label.toLowerCase()}',
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) => _selectNearest(
                        details.localPosition.dx,
                        constraints.maxWidth,
                        points,
                      ),
                      onHorizontalDragUpdate: (details) => _selectNearest(
                        details.localPosition.dx,
                        constraints.maxWidth,
                        points,
                      ),
                      child: CustomPaint(
                        size: Size(constraints.maxWidth, 225),
                        painter: _TrendChartPainter(
                          points: points,
                          selectedIndex: activeIdx!,
                          normalMin: widget.normalMin,
                          normalMax: widget.normalMax,
                          minYFloor: widget.minYFloor,
                          maxYCeil: widget.maxYCeil,
                          primaryColor: primaryCol,
                          secondaryColor: secondaryCol,
                          range: widget.range,
                          palette: cs,
                        ),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 14),
        // Dropset-inspired sliding pill range selector: Hari | Minggu | Bulan | 1 Tahun
        Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: cs.segmentTrack,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: AppMotion.duration(context, AppMotion.standard),
                curve: AppMotion.curve(context),
                alignment: Alignment(pillAlignX, 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / rangeCount,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: cs.cardBg,
                      borderRadius: BorderRadius.circular(999),
                      border: cs.isHighContrast
                          ? Border.all(color: cs.border, width: 1.2)
                          : null,
                      boxShadow: cs.isDark
                          ? null
                          : [
                              BoxShadow(
                                color: const Color(0xFF1C1B1A)
                                    .withValues(alpha: 0.06),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                  ),
                ),
              ),
              Row(
                children: ChartRange.values.map((r) {
                  final selected = r == widget.range;
                  return Expanded(
                    child: InkWell(
                      onTap: () {
                        if (!selected) {
                          HapticFeedback.selectionClick();
                          widget.onRangeChanged(r);
                        }
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Center(
                        child: Text(
                          r.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? cs.textPrimary : cs.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _selectNearest(double dx, double width, List<ChartPoint> points) {
    if (points.isEmpty) return;
    const leftPad = 42.0;
    const rightPad = 16.0;
    final plotW = math.max(1.0, width - leftPad - rightPad);

    int best = 0;
    double bestDist = double.infinity;
    for (var i = 0; i < points.length; i++) {
      final frac = points.length == 1 ? 0.5 : i / (points.length - 1);
      final x = leftPad + frac * plotW;
      final d = (x - dx).abs();
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    if (_selectedIndex != best) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = best);
    }
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            icon,
            size: 18,
            color: enabled ? cs.stone : cs.textMuted.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: cs.textSecondary),
        ),
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<ChartPoint> points;
  final int selectedIndex;
  final double? normalMin;
  final double? normalMax;
  final double minYFloor;
  final double maxYCeil;
  final Color primaryColor;
  final Color? secondaryColor;
  final ChartRange range;
  final AppPalette palette;

  _TrendChartPainter({
    required this.points,
    required this.selectedIndex,
    required this.normalMin,
    required this.normalMax,
    required this.minYFloor,
    required this.maxYCeil,
    required this.primaryColor,
    required this.secondaryColor,
    required this.range,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 42.0;
    const rightPad = 16.0;
    const topPad = 14.0;
    const bottomPad = 32.0;

    final plotRect = Rect.fromLTWH(
      leftPad,
      topPad,
      math.max(1.0, size.width - leftPad - rightPad),
      math.max(1.0, size.height - topPad - bottomPad),
    );

    double dataMin = minYFloor;
    double dataMax = maxYCeil;
    for (final p in points) {
      dataMin = math.min(dataMin, p.primaryValue);
      dataMax = math.max(dataMax, p.primaryValue);
      if (p.secondaryValue != null) {
        dataMin = math.min(dataMin, p.secondaryValue!);
        dataMax = math.max(dataMax, p.secondaryValue!);
      }
    }
    if (normalMax != null) dataMax = math.max(dataMax, normalMax! * 1.15);
    final bool smallScale = dataMax <= 10.0;
    final minY = smallScale
        ? math.max(0.0, (dataMin * 0.85 * 10).floorToDouble() / 10.0)
        : math.max(0.0, (dataMin * 0.9).floorToDouble());
    final maxY = smallScale
        ? math.max(minY + 1.0, (dataMax * 1.15 * 10).ceilToDouble() / 10.0)
        : math.max(minY + 10, (dataMax * 1.12).ceilToDouble());

    double yFor(double v) {
      final frac = ((v - minY) / (maxY - minY)).clamp(0.0, 1.0);
      return plotRect.bottom - frac * plotRect.height;
    }

    double xFor(int index) {
      if (points.length == 1) return plotRect.left + plotRect.width * 0.5;
      return plotRect.left + (index / (points.length - 1)) * plotRect.width;
    }

    // Normal earth-sage zone band
    if (normalMin != null && normalMax != null) {
      final bandTop = yFor(normalMax!);
      final bandBottom = yFor(normalMin!);
      canvas.drawRect(
        Rect.fromLTRB(plotRect.left, bandTop, plotRect.right, bandBottom),
        Paint()
          ..color = palette.isDark
              ? AppColors.normalGreenBar.withValues(alpha: 0.16)
              : AppColors.normalZoneBand.withValues(alpha: 0.72),
      );
    }

    // Horizontal hairline grid lines + Y axis ticks
    const tickCount = 5;
    final axisPaint = Paint()
      ..color = palette.border
      ..strokeWidth = 1;

    for (var i = 0; i <= tickCount; i++) {
      final frac = i / tickCount;
      final val = minY + frac * (maxY - minY);
      final y = plotRect.bottom - frac * plotRect.height;
      canvas.drawLine(
          Offset(plotRect.left, y), Offset(plotRect.right, y), axisPaint);

      final label =
          (maxY - minY) <= 20 ? val.toStringAsFixed(1) : val.round().toString();
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 11,
            color: palette.textSecondary,
            fontFeatures: AppText.tabular,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftPad - 6);
      tp.paint(canvas, Offset(leftPad - tp.width - 8, y - tp.height / 2));
    }

    // Axes lines
    final borderAxis = Paint()
      ..color = palette.border
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(plotRect.left, plotRect.top),
      Offset(plotRect.left, plotRect.bottom),
      borderAxis,
    );
    canvas.drawLine(
      Offset(plotRect.left, plotRect.bottom),
      Offset(plotRect.right, plotRect.bottom),
      borderAxis,
    );

    // Dashed vertical cursor at selected point
    final selX = xFor(selectedIndex);
    final dashPaint = Paint()
      ..color = palette.stone.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    for (double y = plotRect.top; y < plotRect.bottom; y += 7) {
      canvas.drawLine(
        Offset(selX, y),
        Offset(selX, math.min(y + 3.5, plotRect.bottom)),
        dashPaint,
      );
    }

    final hasSecondary = points.any((p) => p.secondaryValue != null);
    if (hasSecondary && secondaryColor != null) {
      _drawSeries(
        canvas,
        points,
        (p) => p.secondaryValue,
        xFor,
        yFor,
        secondaryColor!,
        selectedIndex,
      );
    }

    _drawSeries(
      canvas,
      points,
      (p) => p.primaryValue,
      xFor,
      yFor,
      primaryColor,
      selectedIndex,
    );

    final step = math.max(1, (points.length / 5).ceil());
    final fmt = switch (range) {
      ChartRange.day => DateFormat('HH:mm'),
      ChartRange.week => DateFormat('d MMM'),
      ChartRange.month => DateFormat('d MMM'),
      ChartRange.year => DateFormat('MMM yy'),
    };
    for (var i = 0; i < points.length; i += step) {
      final x = xFor(i);
      final tp = TextPainter(
        text: TextSpan(
          text: fmt.format(points[i].date),
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: i == selectedIndex ? FontWeight.w700 : FontWeight.w400,
            color: i == selectedIndex
                ? palette.textPrimary
                : palette.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final clampedX =
          (x - tp.width / 2).clamp(plotRect.left, plotRect.right - tp.width);
      tp.paint(canvas, Offset(clampedX, plotRect.bottom + 8));
    }
  }

  void _drawSeries(
    Canvas canvas,
    List<ChartPoint> points,
    double? Function(ChartPoint) getter,
    double Function(int) xFor,
    double Function(double) yFor,
    Color color,
    int selectedIndex,
  ) {
    final offsets = <(int, Offset)>[];
    for (var i = 0; i < points.length; i++) {
      final v = getter(points[i]);
      if (v != null) {
        offsets.add((i, Offset(xFor(i), yFor(v))));
      }
    }
    if (offsets.isEmpty) return;

    if (offsets.length > 1) {
      final path = Path()..moveTo(offsets.first.$2.dx, offsets.first.$2.dy);
      for (var i = 1; i < offsets.length; i++) {
        final prev = offsets[i - 1].$2;
        final curr = offsets[i].$2;
        final midX = (prev.dx + curr.dx) / 2;
        path.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: palette.isDark ? 0.8 : 0.62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final (idx, pos) in offsets) {
      final isSel = idx == selectedIndex;
      if (isSel) {
        canvas.drawCircle(
            pos, 9.5, Paint()..color = color.withValues(alpha: 0.22));
      }
      canvas.drawCircle(pos, isSel ? 5.5 : 4.0, Paint()..color = color);
      canvas.drawCircle(
        pos,
        isSel ? 5.5 : 4.0,
        Paint()
          ..color = palette.cardBg
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) => true;
}
