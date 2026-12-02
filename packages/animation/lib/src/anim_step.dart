import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'support.dart';

part 'drawing/boxed.dart';
part 'drawing/cone_geometry.dart';
part 'drawing/cooked.dart';
part 'drawing/covered.dart';
part 'drawing/effects.dart';
part 'drawing/fold_line.dart';
part 'drawing/folded.dart';
part 'drawing/melted.dart';
part 'drawing/roll_shape.dart';
part 'drawing/rolled_log.dart';
part 'drawing/shaped_product.dart';
part 'drawing/still.dart';
part 'drawing/wrap_opening.dart';
part 'drawing/wrap_painters.dart';
part 'drawing/wrap_view.dart';

/// One frame of a running step.
class AnimFrame {
  const AnimFrame({required this.t, required this.elapsed});

  /// Step progress in [0, 1].
  final double t;

  /// Wall time since the step started (for looping effects such as flames).
  final Duration elapsed;
}

/// What a step receives from the orchestrator. Display data only: the
/// engine never reads prices, the selection or the cart (ARC-05).
class AnimStepInput {
  const AnimStepInput({
    required this.product,
    required this.productRect,
    this.cartTarget,
    this.params = const {},
    this.images = const {},
    this.reduceMotion = false,
    this.contents,
    this.baseScale = 1,
    this.lite = false,
  });

  /// The customer's product as drawn when "add" was pressed (snapshot).
  final Widget product;

  /// The same snapshot's pieces alone (no base), same box, when the
  /// orchestrator could capture them: a wrap heaps its filling from them.
  final Widget? contents;

  /// Where the product sits on screen, in the overlay's coordinates.
  final Rect productRect;

  /// Centre of the cart icon, in the overlay's coordinates.
  final Offset? cartTarget;

  /// Step parameters from the category definition.
  final Map<String, Object?> params;

  /// Image URLs resolved from asset data by the orchestrator, by role
  /// (e.g. `hearth`, `fireBack` frames). Never hard-coded names. A running
  /// step gets only the roles its own `images` param declares.
  final Map<String, List<String>> images;

  final bool reduceMotion;

  /// Drawn for a phone's GPU: the same motion, but per-frame effects that
  /// cost a full extra pass there (blurs, layers) are left out or drawn
  /// once and reused. The orchestrator sets it on phones.
  final bool lite;

  /// The product's size scale within its box (the chosen size; 1 at the
  /// largest), so a step can size an effect to the drawn product.
  final double baseScale;
}

/// Extension point (P1-B07): one reusable unit of motion. A step draws the
/// whole overlay frame for its progress; it never changes app state.
abstract interface class AnimStep {
  Widget build(BuildContext context, AnimFrame frame, AnimStepInput input);
}

/// Maps a parent progress [t] to a sub-interval [begin, end] → [0, 1].
double interval(
  double t,
  double begin,
  double end, [
  Curve curve = Curves.linear,
]) {
  if (t <= begin) return 0;
  if (t >= end) return 1;
  return curve.transform((t - begin) / (end - begin));
}
