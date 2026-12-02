part of '../anim_step.dart';

/// Where a finished wrap's parts sit in a box of [size]: the [rim] of its
/// opening, the crepe's own thickness ([lip]), the [tip] where its last two
/// folds meet and the two points ([left], [right]) where its walls run from
/// the rim down to the tip.
class _ConeGeometry {
  factory _ConeGeometry(Size size, WrapOpening opening, List<FoldLine> lines) {
    final rim = fractionRect(opening.ellipse, size);
    final lip = size.width * 0.008;
    final tip = _tipOf(size, opening, lines);
    final edge = rim.inflate(lip);
    final (left, right) = _tangents(edge, tip);
    return _ConeGeometry._(size, rim, lip, tip, edge, left, right);
  }

  const _ConeGeometry._(
    this.size,
    this.rim,
    this.lip,
    this.tip,
    this.edge,
    this.left,
    this.right,
  );

  final Size size;
  final Rect rim;

  /// The crepe's own thickness.
  final double lip;

  /// The point of the cone.
  final Offset tip;

  /// The rim's outer edge.
  final Rect edge;
  final Offset left;
  final Offset right;

  /// Silhouette: the rim, and the walls running straight from the rim's
  /// sides (tangent) down to the point where the folds meet.
  Path cone(Size _) => Path.combine(
    PathOperation.union,
    Path()..addOval(edge),
    Path()..addPolygon([tip, left, right], true),
  );

  /// The paper cone: wider than the wrap and cut on a slant, so its
  /// corners stand out beside the rim and its edges along the walls.
  List<Offset> get sleeve => [
    tip + Offset(0, lip * 2),
    Offset(edge.left - edge.width * 0.08, edge.center.dy + edge.height * 0.12),
    Offset(edge.right + edge.width * 0.11, edge.center.dy - edge.height * 0.1),
  ];

  /// The wrap's outline, with its paper cone when it has one.
  Path outline(Size s, {required bool paper}) => paper
      ? Path.combine(
          PathOperation.union,
          cone(s),
          Path()..addPolygon(sleeve, true),
        )
      : cone(s);

  /// [p] as an alignment within the box.
  Alignment alignmentOf(Offset p) =>
      Alignment(p.dx / size.width * 2 - 1, p.dy / size.height * 2 - 1);

  /// Clockwise angle of [p] around the tip, in [0, 2pi).
  double angleAroundTip(Offset p) {
    final a = atan2(p.dy - tip.dy, p.dx - tip.dx);
    return a < 0 ? a + 2 * pi : a;
  }

  /// Where the last two folds cross (the point of the cone); without two
  /// lines, the bottom of the frame.
  static Offset _tipOf(Size size, WrapOpening opening, List<FoldLine> lines) {
    Offset at(Offset f) => fractionOffset(f, size);
    if (lines.length >= 2) {
      final l1 = lines[lines.length - 2], l2 = lines.last;
      final p = at(l1.a), r = at(l1.b) - p;
      final q = at(l2.a), d = at(l2.b) - q;
      final den = r.dx * d.dy - r.dy * d.dx;
      if (den.abs() > 1e-9) {
        final t = ((q.dx - p.dx) * d.dy - (q.dy - p.dy) * d.dx) / den;
        return p + r * t;
      }
    }
    final f = opening.frame ?? opening.ellipse;
    return at(Offset(f.center.dx, f.bottom));
  }

  /// The two points where lines from [tip] touch [oval] (its outline as
  /// seen from the point).
  static (Offset, Offset) _tangents(Rect oval, Offset tip) {
    var left = oval.centerLeft, right = oval.centerRight;
    var minA = double.infinity, maxA = -double.infinity;
    for (var i = 0; i < 360; i++) {
      final th = i * pi / 180;
      final pt = Offset(
        oval.center.dx + oval.width / 2 * cos(th),
        oval.center.dy + oval.height / 2 * sin(th),
      );
      final a = atan2(pt.dx - tip.dx, tip.dy - pt.dy); // angle from vertical
      if (a < minA) (minA, left) = (a, pt);
      if (a > maxA) (maxA, right) = (a, pt);
    }
    return (left, right);
  }
}
