part of '../anim_step.dart';

/// The back image a step was given (role `back`), if any.
Widget? backImage(AnimStepInput input) {
  final url = input.images['back']?.firstOrNull;
  if (url == null) return null;
  return stepImage(url, fit: BoxFit.contain);
}

/// The product as the sequence has shaped it so far: baked, then shaped by
/// the first of [_shapes] its step params ask for (boxed, a covered pan,
/// rolled or folded), or flat when none does.
Widget shapedProduct(AnimStepInput input, {double coverProgress = 1}) {
  final baked = Cooked(amount: 1, lite: input.lite, child: input.product);
  for (final shape in _shapes) {
    if (shape(input, baked, coverProgress) case final shaped?) return shaped;
  }
  return baked;
}

/// How a step param shapes the [baked] product; null when that param is
/// not given. A new shape is one more function in [_shapes].
typedef _Shape =
    Widget? Function(AnimStepInput input, Widget baked, double coverProgress);

/// The shapes, in the order they win when the params ask for several.
const List<_Shape> _shapes = [_boxed, _pan, _rolled, _folded];

/// Closed in its box (step param `box`, see [Boxed]).
Widget? _boxed(AnimStepInput input, Widget baked, double _) =>
    switch (BoxSpec.from(input.params['box'])) {
      final box? => Boxed(
        spec: box,
        baseScale: input.baseScale,
        product: baked,
      ),
      null => null,
    };

/// Melted (step param `melt`) and covered with film (param `cover`): a
/// baked pan of cheese, see [Melted] and [Covered].
Widget? _pan(AnimStepInput input, Widget baked, double coverProgress) {
  final melt = MeltSpec.from(input.params['melt']);
  final cover = CoverSpec.from(input.params['cover']);
  if (melt == null && cover == null) return null;
  var out = baked;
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

/// Rolled into a log (step param `roll`, see [RollShape]).
Widget? _rolled(AnimStepInput input, Widget baked, double _) =>
    switch (RollShape.from(input.params['roll'])) {
      final roll? => rolledProduct(input, roll, baked),
      null => null,
    };

/// Folded along the first `folds` of its fold `lines` (step params), the
/// folded parts showing the back.
Widget? _folded(AnimStepInput input, Widget baked, double _) {
  final folds = (input.params['folds'] as num?)?.toInt() ?? 0;
  if (folds <= 0) return null;
  return Folded(
    lines: FoldLine.listFrom(input.params['lines']),
    count: folds,
    product: baked,
    back: backImage(input),
    opening: WrapOpening.from(input.params['opening']),
    contents: bakedContents(input),
    lite: input.lite,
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
