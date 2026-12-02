part of '../anim_step.dart';

/// A straight fold line across the product, in fractions of its box (0..1).
/// The part on the side where `cross(b - a, p - a) < 0` folds over (for a
/// horizontal line from left to right, that is the part above it).
class FoldLine {
  const FoldLine(this.a, this.b);

  final Offset a;
  final Offset b;

  /// From a step param `lines`: `[[x1, y1, x2, y2], ...]`.
  static List<FoldLine> listFrom(Object? raw) => [
    if (raw is List)
      for (final l in raw)
        if (l is List && l.length == 4)
          FoldLine(
            Offset((l[0] as num).toDouble(), (l[1] as num).toDouble()),
            Offset((l[2] as num).toDouble(), (l[3] as num).toDouble()),
          ),
  ];

  @override
  bool operator ==(Object other) =>
      other is FoldLine && other.a == a && other.b == b;

  @override
  int get hashCode => Object.hash(a, b);

  /// The folding side of the line, as a large polygon in box pixels.
  Path foldingSide(Size size) {
    final pa = fractionOffset(a, size), pb = fractionOffset(b, size);
    final d = pb - pa;
    final u = d / d.distance;
    // Left normal in screen coordinates (y down): cross < 0 side.
    final n = Offset(u.dy, -u.dx);
    final far = size.longestSide * 4;
    return Path()..addPolygon([
      pa - u * far,
      pb + u * far,
      pb + u * far + n * far,
      pa - u * far + n * far,
    ], true);
  }

  /// The mirror image across the line: where the folded part lands.
  Matrix4 reflection(Size size) {
    final pa = fractionOffset(a, size);
    final d = fractionOffset(b, size) - pa;
    final u = d / d.distance;
    final m00 = 2 * u.dx * u.dx - 1, m01 = 2 * u.dx * u.dy;
    final m11 = 2 * u.dy * u.dy - 1;
    final tx = pa.dx - (m00 * pa.dx + m01 * pa.dy);
    final ty = pa.dy - (m01 * pa.dx + m11 * pa.dy);
    return Matrix4(m00, m01, 0, 0, m01, m11, 0, 0, 0, 0, 1, 0, tx, ty, 0, 1);
  }

  /// A turn of [angle] about the line, in 3D with [perspective]; at pi it
  /// equals [reflection] (the fold is complete).
  Matrix4 turn(Size size, double angle, double perspective) {
    final pa = fractionOffset(a, size);
    final d = fractionOffset(b, size) - pa;
    final phi = atan2(d.dy, d.dx);
    final c = size.center(Offset.zero);
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..setEntry(3, 2, perspective)
      ..translateByDouble(pa.dx - c.dx, pa.dy - c.dy, 0, 1)
      ..rotateZ(phi)
      ..rotateX(angle)
      ..rotateZ(-phi)
      ..translateByDouble(-pa.dx, -pa.dy, 0, 1);
  }
}

/// The area of the box no earlier fold took away.
Path _unfolded(Size size, List<FoldLine> lines) {
  var keep = Path()..addRect(Offset.zero & size);
  for (final l in lines) {
    keep = Path.combine(PathOperation.difference, keep, l.foldingSide(size));
  }
  return keep;
}
