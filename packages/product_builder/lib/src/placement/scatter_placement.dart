import 'dart:math';

import 'placement_params.dart';
import 'placement_strategy.dart';
import 'stable_random.dart';

/// Scatter (CLAUDE.md 4.3): a fixed seed derived from the ingredient id, and a
/// different seed per extra unit so extras never cover the default pieces.
class ScatterPlacement implements PlacementStrategy {
  const ScatterPlacement();

  @override
  List<PiecePlacement> place({
    required String ingredientId,
    required int unit,
    required int variantCount,
    required Map<String, num> params,
    double density = 1,
  }) {
    final radius = (params.paramFor('radius', ingredientId) ?? 0.78).toDouble();
    // Pieces are drawn smaller at a larger size (pieceShrink): so are gaps.
    final minGap =
        (params.paramFor('minGap', ingredientId) ?? 0.18).toDouble() /
        pieceShrink(density);
    final rnd = StableRandom(stableSeed('$ingredientId#$unit'));
    return sampleApart(
      count: params.pieceCountFor(ingredientId, density),
      minGap: minGap,
      rnd: rnd,
      variantCount: variantCount,
      // Uniform over the disc.
      sample: () {
        final r = radius * sqrt(rnd.nextDouble());
        final a = rnd.nextDouble() * 2 * pi;
        return (r * cos(a), r * sin(a));
      },
    );
  }
}
