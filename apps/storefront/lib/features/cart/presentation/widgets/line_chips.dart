import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/cart_line_view.dart';

/// A line's choices as chips: size and options neutral, extras as tinted
/// "+" chips, removals as a dashed chip with the name struck through, so
/// "No X" never looks like an extra. [split] puts the changes on a second
/// row (phones).
class LineChips extends StatelessWidget {
  const LineChips({super.key, required this.view, this.split = true});

  final CartLineView view;
  final bool split;

  @override
  Widget build(BuildContext context) {
    final choices = [
      if (view.sizeName != null) _Chip.choice(view.sizeName!),
      for (final o in view.optionNames) _Chip.choice(o),
    ];
    final changes = [
      for (final (name, qty) in view.extras)
        _Chip.extra(AppStrings.extraLabel(name, qty)),
      for (final name in view.removed) _RemovedChip(name),
    ];
    Widget wrap(List<Widget> chips) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(spacing: 6, runSpacing: 6, children: chips),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (split) ...[
          if (choices.isNotEmpty) wrap(choices),
          if (changes.isNotEmpty) wrap(changes),
        ] else if (choices.isNotEmpty || changes.isNotEmpty)
          wrap([...choices, ...changes]),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip.choice(this.label)
    : background = AppColors.surface,
      border = AppColors.surface,
      color = AppColors.text;

  const _Chip.extra(this.label)
    : background = AppColors.primaryTint,
      border = AppColors.primaryTintBorder,
      color = AppColors.primary;

  final String label;
  final Color background;
  final Color border;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// "No ~~Onion~~" in a dashed pill.
class _RemovedChip extends StatelessWidget {
  const _RemovedChip(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.text,
    );
    return CustomPaint(
      painter: const _DashedPillPainter(color: AppColors.textMuted),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text.rich(
          TextSpan(
            style: style,
            children: [
              TextSpan(text: '${AppStrings.without} '),
              TextSpan(
                text: name,
                style: const TextStyle(
                  decoration: TextDecoration.lineThrough,
                  decorationThickness: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedPillPainter extends CustomPainter {
  const _DashedPillPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(size.height)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPillPainter old) => old.color != color;
}
