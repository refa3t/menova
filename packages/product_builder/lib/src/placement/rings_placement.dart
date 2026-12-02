import 'dart:math';

import 'placement_params.dart';
import 'placement_strategy.dart';
import 'stable_random.dart';

/// Rings: pieces evenly spread on concentric, evenly spaced rings, each ring's
/// count proportional to its circumference. Every ingredient gets its own
/// angular offset so ingredients interleave, and each extra unit is rotated
/// and nudged radially so it never sits on the previous unit.
class RingsPlacement implements PlacementStrategy {
  const RingsPlacement();

  static const _golden = 2.399963229728653; // radians

  @override
  List<PiecePlacement> place({
    required String ingredientId,
    required int unit,
    required int variantCount,
    required Map<String, num> params,
    double density = 1,
  }) {
    final count = params.pieceCountFor(ingredientId, density);
    if (count <= 0) return const [];
    final radius = (params.paramFor('radius', ingredientId) ?? 0.74).toDouble();
    final rings = max(1, (sqrt(count / 3)).round());
    final radii = _ringRadii(rings, radius);
    final counts = _ringCounts(count, radii);

    final rnd = StableRandom(stableSeed('$ingredientId#$unit'));
    final idOffset = (stableSeed(ingredientId) % 3600) / 3600 * 2 * pi;
    // Extra units shift radially inward/outward alternately.
    final ringGap = radius / rings;
    final radialNudge = unit == 0 ? 0.0 : (unit.isOdd ? -0.3 : 0.3) * ringGap;

    final pieces = <PiecePlacement>[];
    for (var k = 0; k < rings; k++) {
      final n = counts[k];
      if (n == 0) continue;
      final step = 2 * pi / n;
      final start = idOffset + k * _golden + unit * (step / 2 + 0.37);
      final r = (radii[k] + radialNudge).clamp(0.0, radius);
      for (var i = 0; i < n; i++) {
        final a = start + i * step;
        pieces.add(
          PiecePlacement(
            dx: r * cos(a),
            dy: r * sin(a),
            rotation: rnd.nextDouble() * 2 * pi,
            scale: 0.95 + rnd.nextDouble() * 0.1,
            variant: pickVariant(rnd, variantCount),
          ),
        );
      }
    }
    return pieces;
  }

  /// Evenly spaced rings, the outermost on the allowed [radius] and the
  /// innermost near the center.
  static List<double> _ringRadii(int rings, double radius) => [
    for (var k = 0; k < rings; k++) radius * (k + 0.75) / (rings - 0.25),
  ];

  /// [count] pieces shared by ring circumference, so density is uniform
  /// across the disc; the remainder goes to the outer rings first.
  static List<int> _ringCounts(int count, List<double> radii) {
    final rings = radii.length;
    final total = radii.fold<double>(0, (s, r) => s + r);
    final counts = [for (final r in radii) (count * r / total).floor()];
    var missing = count - counts.fold<int>(0, (s, c) => s + c);
    for (var k = rings - 1; missing > 0; k = (k - 1) % rings, missing--) {
      counts[k]++;
    }
    return counts;
  }
}
