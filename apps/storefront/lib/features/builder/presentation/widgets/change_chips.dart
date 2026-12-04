import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../builder_changes.dart';

/// The "your changes" line under the price (screens proposal a): the size
/// and choices, "+ Pepperoni ×2" for extras and "No ~~Onion~~" for removed
/// defaults, as chips. Nothing when there is nothing to show.
class ChangeChips extends StatelessWidget {
  const ChangeChips({super.key, required this.changes});

  final BuilderChanges changes;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return AnimatedSize(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: AlignmentDirectional.topStart,
      child: changes.isEmpty
          ? const SizedBox(width: double.infinity)
          : Semantics(
              container: true,
              label: AppStrings.yourChanges,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (changes.sizeName case final size?)
                      _Chip.choice(Text(size)),
                    for (final name in changes.optionNames)
                      _Chip.choice(Text(name)),
                    for (final (name, qty) in changes.extras)
                      _Chip.extra(Text(AppStrings.addedIngredient(name, qty))),
                    for (final name in changes.removed)
                      _Chip.removed(
                        Text.rich(
                          TextSpan(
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
                  ],
                ),
              ),
            ),
    );
  }
}

enum _ChipKind { choice, extra, removed }

class _Chip extends StatelessWidget {
  const _Chip.choice(this.label) : kind = _ChipKind.choice;
  const _Chip.extra(this.label) : kind = _ChipKind.extra;
  const _Chip.removed(this.label) : kind = _ChipKind.removed;

  final Widget label;
  final _ChipKind kind;

  @override
  Widget build(BuildContext context) {
    final (fill, border, color) = switch (kind) {
      _ChipKind.choice => (
        AppColors.surface,
        AppColors.surface,
        AppColors.text,
      ),
      _ChipKind.extra => (
        AppColors.extraFill,
        AppColors.extraBorder,
        AppColors.primary,
      ),
      _ChipKind.removed => (AppColors.card, null, AppColors.text),
    };
    final chip = DecoratedBox(
      decoration: ShapeDecoration(
        color: fill,
        shape: StadiumBorder(
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
          ),
          child: label,
        ),
      ),
    );
    if (kind != _ChipKind.removed) return chip;
    return CustomPaint(foregroundPainter: const _DashedStadium(), child: chip);
  }
}

/// A dashed pill outline: a removed default is "not there".
class _DashedStadium extends CustomPainter {
  const _DashedStadium();

  static const _dash = 4.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          rect.deflate(0.5),
          Radius.circular(size.height / 2),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.textMuted;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedStadium oldDelegate) => false;
}
