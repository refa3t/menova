import 'dart:math';

/// One piece of an ingredient on the canvas, in normalized base coordinates:
/// (0,0) is the base center, radius 1 is the base edge.
class PiecePlacement {
  const PiecePlacement({
    required this.dx,
    required this.dy,
    required this.rotation,
    required this.scale,
    required this.variant,
  });

  final double dx;
  final double dy;

  /// Radians.
  final double rotation;
  final double scale;

  /// Index into the ingredient's shape variants.
  final int variant;
}

/// Extension point (P1-B07): decides where an ingredient unit's pieces go.
abstract interface class PlacementStrategy {
  /// Pieces for quantity unit [unit] (0-based) of [ingredientId]. Must be
  /// deterministic: same inputs, same output, on every rebuild and platform.
  /// [density] multiplies the piece count (e.g. larger sizes get more).
  List<PiecePlacement> place({
    required String ingredientId,
    required int unit,
    required int variantCount,
    required Map<String, num> params,
    double density = 1,
  });
}

/// One quantity unit of an ingredient, as a [JointPlacement] lays it out.
class PlacementUnit {
  const PlacementUnit({
    required this.ingredientId,
    required this.unit,
    this.variantCount = 1,
  });

  final String ingredientId;

  /// 0-based quantity unit.
  final int unit;
  final int variantCount;
}

/// A strategy that lays out several ingredients together, so their pieces
/// share the surface instead of each ingredient on its own (where two
/// ingredients can land on each other).
abstract interface class JointPlacement implements PlacementStrategy {
  /// Pieces for each of [units], in the same order. The first [together]
  /// units are one batch (e.g. the product as opened), laid out the same
  /// whatever their order in the list; every later unit comes after them,
  /// in list order, around everything before it, so adding a unit never
  /// moves an earlier one. [placed] may hold the result for a prefix of
  /// [units] (same inputs, the whole batch at least): it is kept, and only
  /// the rest is laid out. Deterministic, like [PlacementStrategy.place].
  List<List<PiecePlacement>> placeAll({
    required List<PlacementUnit> units,
    required Map<String, num> params,
    int together = 0,
    double density = 1,
    List<List<PiecePlacement>> placed = const [],
  });
}

/// A strategy whose ingredient is drawn as lines rather than pieces: a
/// liquid (sauce). The canvas draws each polyline, in normalized base
/// coordinates like [PiecePlacement].
abstract interface class LinePlacement implements PlacementStrategy {
  /// The lines of quantity unit [unit] (0-based) of [ingredientId].
  /// Deterministic, like [PlacementStrategy.place].
  List<List<({double x, double y})>> lines({
    required String ingredientId,
    required int unit,
    required Map<String, num> params,
    double density = 1,
  });
}

/// How much smaller pieces are drawn at [density]: a larger size carries
/// more pieces of the same look, not bigger ones (the canvas itself grows
/// with the size, by the square root of [density]).
double pieceShrink(double density) => sqrt(max(density, 1e-6));
