import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../domain/chart_scale.dart';
import '../domain/sales_report.dart';
import 'report_parts.dart';

/// Sales per day as columns (one series, one colour): the time runs with the
/// reading direction, each day shows its figures on hover or long press,
/// and the best day carries its value. The table view holds every value.
class DailySalesChart extends StatelessWidget {
  const DailySalesChart(this.days, {super.key});

  final List<PeriodSales> days;

  static const _plot = 180.0, _headroom = 20.0, _axis = 26.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final peak = days.fold(0, (m, d) => max(m, d.totals.sales));
    final (step, steps) = chartScale(peak);
    final top = step * steps;
    final peakAt = days.indexWhere((d) => d.totals.sales == peak);
    final week = days.length <= 7;
    String label(DateTime d) =>
        week ? AppStrings.weekday(d) : '${d.day}/${d.month}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
        child: SizedBox(
          height: _headroom + _plot + _axis,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The scale, on the side the days start from.
              SizedBox(
                width: 56,
                child: Stack(
                  children: [
                    for (var i = 0; i <= steps; i++)
                      PositionedDirectional(
                        top: _headroom + _plot * (1 - i / steps) - 8,
                        start: 0,
                        end: 8,
                        child: Text(
                          AppStrings.pounds(step * i),
                          style: small?.merge(tabularFigures),
                          textAlign: TextAlign.end,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned(
                      top: _headroom,
                      left: 0,
                      right: 0,
                      height: _plot,
                      child: CustomPaint(
                        painter: _GridPainter(scheme.outlineVariant, steps),
                      ),
                    ),
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final slot = box.maxWidth / days.length;
                          // Thin columns with a 2px gap, never wider than 24.
                          final width = min(24.0, max(1.0, slot - 2));
                          // Date labels where they fit.
                          final every = max(
                            1,
                            (days.length * (week ? 56 : 44) / box.maxWidth)
                                .ceil(),
                          );
                          return Row(
                            children: [
                              for (final (i, d) in days.indexed)
                                Expanded(
                                  child: _DayColumn(
                                    day: d,
                                    width: width,
                                    height: _plot * d.totals.sales / top,
                                    peakValue: i == peakAt && peak > 0
                                        ? AppStrings.pounds(peak)
                                        : null,
                                    label: i % every == 0
                                        ? label(d.start)
                                        : null,
                                    labelStyle: small,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One day: its column grown from the baseline (the best day's value just
/// above it), and the whole slot as the hover and long-press target.
class _DayColumn extends StatefulWidget {
  const _DayColumn({
    required this.day,
    required this.width,
    required this.height,
    required this.peakValue,
    required this.label,
    required this.labelStyle,
  });

  final PeriodSales day;
  final double width;
  final double height;
  final String? peakValue;
  final String? label;
  final TextStyle? labelStyle;

  @override
  State<_DayColumn> createState() => _DayColumnState();
}

class _DayColumnState extends State<_DayColumn> {
  var _hover = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = widget.day;
    final tip = AppStrings.dayTip(d.start, d.totals.orders, d.totals.sales);
    return Tooltip(
      message: tip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Semantics(
          label: tip,
          child: ColoredBox(
            // Transparent, but part of the hit target.
            color: _hover
                ? scheme.primary.withValues(alpha: 0.06)
                : const Color(0x00000000),
            child: Column(
              children: [
                SizedBox(
                  height: DailySalesChart._headroom + DailySalesChart._plot,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (widget.peakValue case final v?)
                        SizedBox(
                          height: 16,
                          child: OverflowBox(
                            maxWidth: 80,
                            child: Text(
                              v,
                              style: widget.labelStyle?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      Container(
                        width: widget.width,
                        height: widget.height,
                        decoration: BoxDecoration(
                          color: _hover
                              ? Color.lerp(scheme.primary, Colors.white, 0.2)
                              : scheme.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: DailySalesChart._axis,
                  child: widget.label == null
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: OverflowBox(
                            maxWidth: 80,
                            child: Text(
                              widget.label!,
                              style: widget.labelStyle,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hairline gridlines at each step of the scale, the lowest the baseline.
class _GridPainter extends CustomPainter {
  const _GridPainter(this.color, this.steps);

  final Color color;
  final int steps;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 0; i <= steps; i++) {
      final y = size.height * i / steps;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.steps != steps;
}
