import 'dart:math';

import 'placement_params.dart';
import 'placement_strategy.dart';
import 'stable_random.dart';

/// Drizzle (P2-04): pieces follow gentle wavy lines across the surface, each
/// piece turned along its line, like a sauce poured from a bottle. `lines`
/// sets how many lines one unit draws, `wave` their amplitude; each extra
/// unit draws its lines between the previous ones.
class DrizzlePlacement implements PlacementStrategy {
  const DrizzlePlacement();

  /// The waves' frequency.
  static const _freq = 7.0;

  @override
  List<PiecePlacement> place({
    required String ingredientId,
    required int unit,
    required int variantCount,
    required Map<String, num> params,
    double density = 1,
  }) {
    num? param(String key) => params.paramFor(key, ingredientId);
    final count = params.pieceCountFor(ingredientId, density, fallback: 12);
    final lines = max(1, (param('lines') ?? 3).round());
    if (count <= 0) return const [];
    final radius = (param('radius') ?? 0.78).toDouble();
    final wave = (param('wave') ?? 0.07).toDouble();
    final centre = params.offsetFor(ingredientId);
    final rnd = StableRandom(stableSeed('$ingredientId#drizzle#$unit'));
    // Lines spread over the disc; extra units sit half a spacing apart.
    final spacing = 2 * radius / (lines + 1);
    // Each ingredient gets its own stable offset, so two sauces interleave
    // instead of covering each other; extra units sit between earlier lines.
    final own =
        ((stableSeed('$ingredientId#lines') % 1000) / 1000 - 0.5) *
        spacing *
        0.9;
    final shift = own + unit * spacing / (unit + 1);
    final perLine = max(2, (count / lines).round());
    final phase = (stableSeed(ingredientId) % 628) / 100;
    final pieces = <PiecePlacement>[];
    for (var l = 0; l < lines; l++) {
      final y0 = -radius + spacing * (l + 1) + shift - spacing / 2;
      // Leave room for the wave so no piece crosses the edge.
      final yMax = min(radius, y0.abs() + wave);
      final span = sqrt(max(0.0, radius * radius - yMax * yMax)) * 0.92;
      for (var i = 0; i < perLine; i++) {
        final t = perLine == 1 ? 0.5 : i / (perLine - 1);
        final x = -span + 2 * span * t;
        final y = y0 + wave * sin(_freq * x + phase + l);
        final slope = wave * _freq * cos(_freq * x + phase + l);
        pieces.add(
          PiecePlacement(
            dx: x + centre.x,
            dy: y + centre.y,
            rotation: atan(slope),
            scale: 0.9 + rnd.nextDouble() * 0.2,
            variant: pickVariant(rnd, variantCount),
          ),
        );
      }
    }
    return pieces;
  }
}
