part of '../anim_step.dart';

/// The back image a step was given (role `back`), if any.
Widget? backImage(AnimStepInput input) {
  final url = input.images['back']?.firstOrNull;
  if (url == null) return null;
  return stepImage(url, fit: BoxFit.contain);
}

/// The product as the sequence has shaped it so far: baked and flat, or
/// folded along the first `folds` of its fold `lines` (step params), the
/// folded parts showing the back.
Widget shapedProduct(AnimStepInput input, {double coverProgress = 1}) {
  final lite = input.lite;
  final folds = (input.params['folds'] as num?)?.toInt() ?? 0;
  final melt = MeltSpec.from(input.params['melt']);
  final cover = CoverSpec.from(input.params['cover']);
  // Closed in its box (step param `box`, see [Boxed]).
  if (BoxSpec.from(input.params['box']) case final box?) {
    final baked = Cooked(amount: 1, lite: lite, child: input.product);
    return Boxed(spec: box, baseScale: input.baseScale, product: baked);
  }
  // Melted (step param `melt`) and covered with film (param `cover`): a
  // baked pan of cheese, see [Melted] and [Covered].
  if (melt != null || cover != null) {
    Widget out = Cooked(amount: 1, lite: lite, child: input.product);
    if (melt != null) {
      out = Melted(
        amount: 1,
        spec: melt,
        baseScale: input.baseScale,
        contents: bakedContents(input),
        child: out,
      );
    }
    if (cover != null) {
      out = Covered(
        progress: coverProgress,
        spec: cover,
        baseScale: input.baseScale,
        child: out,
      );
    }
    return out;
  }
  final baked = Cooked(amount: 1, lite: lite, child: input.product);
  // Rolled into a log (step param `roll`, see [RollShape]).
  if (RollShape.from(input.params['roll']) case final roll?) {
    return rolledProduct(input, roll, baked);
  }
  if (folds <= 0) return baked;
  return Folded(
    lines: FoldLine.listFrom(input.params['lines']),
    count: folds,
    product: baked,
    back: backImage(input),
    opening: WrapOpening.from(input.params['opening']),
    contents: bakedContents(input),
    lite: lite,
  );
}

/// The product's pieces alone, baked like the product, when given.
Widget? bakedContents(AnimStepInput input) => switch (input.contents) {
  final c? => Cooked(amount: 1, lite: input.lite, child: c),
  null => null,
};

/// The cooking surface (role `surface`) under the product, slightly larger.
Widget? surfaceUnder(AnimStepInput input, {double opacity = 1}) {
  final url = input.images['surface']?.firstOrNull;
  if (url == null || opacity <= 0) return null;
  return Positioned.fromRect(
    rect: Rect.fromCenter(
      center: input.productRect.center,
      width: input.productRect.width * 1.16,
      height: input.productRect.height * 1.16,
    ),
    child: stepImage(
      url,
      fit: BoxFit.contain,
      opacity: opacity.clamp(0.0, 1.0),
    ),
  );
}
