import 'dart:math';

import 'placement_strategy.dart';
import 'stable_random.dart';

/// Reading the definition's placement params, shared by the strategies and
/// the canvas. Internal to the engine: not exported.
extension PlacementParams on Map<String, num> {
  /// The value of [key] for [ingredientId]: its own override
  /// (`key:ingredientId`), else the shared one.
  num? paramFor(String key, String ingredientId) =>
      this['$key:$ingredientId'] ?? this[key];

  /// Pieces one unit of [ingredientId] carries at [density]
  /// (`piecesPerUnit`, [fallback] when unset).
  int pieceCountFor(String ingredientId, double density, {num fallback = 8}) =>
      ((paramFor('piecesPerUnit', ingredientId) ?? fallback) * density).round();

  /// A piece's size as a share of the base diameter (`pieceSize`), before
  /// [pieceShrink].
  double pieceSizeFor(String ingredientId) =>
      (paramFor('pieceSize', ingredientId) ?? 0.14).toDouble();

  /// The centre the strategy lays out around (`offsetX`, `offsetY`).
  ({double x, double y}) offsetFor(String ingredientId) => (
    x: (paramFor('offsetX', ingredientId) ?? 0).toDouble(),
    y: (paramFor('offsetY', ingredientId) ?? 0).toDouble(),
  );
}

/// A random shape variant out of [variantCount] (the first when there is
/// one or none, drawing nothing from [rnd]).
int pickVariant(StableRandom rnd, int variantCount) =>
    variantCount <= 1 ? 0 : rnd.nextInt(variantCount);

double distance(double x1, double y1, double x2, double y2) =>
    sqrt((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2));

/// Rejection sampling: up to [count] pieces at the spots [sample] draws
/// (around the centre [ox], [oy]), each one a gap away from the others. The
/// gap relaxes from [minGap] towards 0 as attempts grow, so dense layers
/// still fill.
List<PiecePlacement> sampleApart({
  required int count,
  required double minGap,
  required StableRandom rnd,
  required int variantCount,
  required (double, double) Function() sample,
  double ox = 0,
  double oy = 0,
}) {
  final maxAttempts = count * 40;
  final pieces = <PiecePlacement>[];
  var attempts = 0;
  while (pieces.length < count && attempts < maxAttempts) {
    attempts++;
    final (x, y) = sample();
    final gap = minGap * (1 - attempts / maxAttempts);
    if (pieces.any((p) => distance(p.dx - ox, p.dy - oy, x, y) < gap)) {
      continue;
    }
    pieces.add(
      PiecePlacement(
        dx: x + ox,
        dy: y + oy,
        rotation: rnd.nextDouble() * 2 * pi,
        scale: 0.85 + rnd.nextDouble() * 0.3,
        variant: pickVariant(rnd, variantCount),
      ),
    );
  }
  return pieces;
}
