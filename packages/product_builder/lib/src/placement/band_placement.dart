import 'dart:math';

import 'placement_params.dart';
import 'placement_strategy.dart';
import 'stable_random.dart';

/// Band (P2-04): pieces fill a horizontal strip across the middle, where a
/// crepe's filling sits before folding. `bandWidth` is the strip height as a
/// fraction of the diameter; pieces stay inside `radius`. Extra units use
/// their own seed, so they land between the default pieces.
class BandPlacement implements PlacementStrategy {
  const BandPlacement();

  @override
  List<PiecePlacement> place({
    required String ingredientId,
    required int unit,
    required int variantCount,
    required Map<String, num> params,
    double density = 1,
  }) {
    num? param(String key) => params.paramFor(key, ingredientId);
    final radius = (param('radius') ?? 0.8).toDouble();
    final half = (param('bandWidth') ?? 0.42).toDouble(); // of the diameter
    final minGap = (param('minGap') ?? 0.14).toDouble() / pieceShrink(density);
    // Optional centre of the strip (e.g. the middle of a half-moon base).
    final centre = params.offsetFor(ingredientId);
    final rnd = StableRandom(stableSeed('$ingredientId#band#$unit'));
    return sampleApart(
      count: params.pieceCountFor(ingredientId, density),
      minGap: minGap,
      rnd: rnd,
      variantCount: variantCount,
      ox: centre.x,
      oy: centre.y,
      sample: () {
        final y = (rnd.nextDouble() * 2 - 1) * half;
        final span = sqrt(max(0.0, radius * radius - y * y));
        final x = (rnd.nextDouble() * 2 - 1) * span;
        return (x, y);
      },
    );
  }
}
