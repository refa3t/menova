part of '../anim_step.dart';

/// The open end of a wrap (step param `opening`, fractions of the box):
/// `ellipse` `[cx, cy, rx, ry]` is the rim at the top, `contents`
/// `[x0, y0, x1, y1]` the part of the product that fills it (the filling),
/// the optional `frame` `[x0, y0, x1, y1]` the wrap's bounds, which it grows
/// into to fill the box once finished, and the optional `sleeve`
/// (`#RRGGBB`) the colour of a paper cone it is served in.
class WrapOpening {
  const WrapOpening({
    required this.ellipse,
    required this.contents,
    this.frame,
    this.sleeve,
  });

  final Rect ellipse;
  final Rect contents;
  final Rect? frame;
  final Color? sleeve;

  @override
  bool operator ==(Object other) =>
      other is WrapOpening &&
      other.ellipse == ellipse &&
      other.contents == contents &&
      other.frame == frame &&
      other.sleeve == sleeve;

  @override
  int get hashCode => Object.hash(ellipse, contents, frame, sleeve);

  /// Where the filling (the product's [contents] region, box pixels of
  /// [size]) is drawn in the finished wrap's opening, before its zoom: fitted
  /// to the rim and, with the pieces [apart] from the product, flattened at
  /// the rim's tilt into a low heap. [grow], [lift] and [flip] vary a layer.
  Matrix4 filling(
    Size size, {
    bool apart = true,
    double grow = 1,
    double lift = 0,
    bool flip = false,
  }) {
    final rim = fractionRect(ellipse, size);
    final region = fractionRect(contents, size);
    final heapTop = rim.top + rim.height * 0.07;
    final target = Rect.fromLTRB(
      rim.left - rim.width * 0.03,
      heapTop - rim.height * 0.08,
      rim.right + rim.width * 0.03,
      rim.bottom + rim.height * 0.25,
    );
    final scale = target.width / region.width;
    // With the pieces apart, the filling is seen at the rim's tilt:
    // flattened in depth like the opening itself, centred a little above
    // the rim's middle, so only the pieces' ragged top edge rises above the
    // rim (a low heap, owner reference).
    final squash = apart ? 0.55 : 1.0;
    final middle = apart
        ? rim.center - Offset(0, rim.height * 0.1)
        : target.center;
    final k = scale * grow;
    final c = middle - Offset(0, lift);
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(flip ? -k : k, k * squash, 1, 1)
      ..translateByDouble(-region.center.dx, -region.center.dy, 0, 1);
  }

  /// The same wrap before it goes into its paper (still on the griddle).
  WrapOpening get unwrapped =>
      WrapOpening(ellipse: ellipse, contents: contents, frame: frame);

  static WrapOpening? from(Object? raw) {
    if (raw is! Map) return null;
    final e = raw['ellipse'], c = raw['contents'], f = raw['frame'];
    if (e is! List || e.length != 4 || c is! List || c.length != 4) {
      return null;
    }
    double n(Object? v) => (v as num).toDouble();
    return WrapOpening(
      ellipse: Rect.fromCenter(
        center: Offset(n(e[0]), n(e[1])),
        width: 2 * n(e[2]),
        height: 2 * n(e[3]),
      ),
      contents: Rect.fromLTRB(n(c[0]), n(c[1]), n(c[2]), n(c[3])),
      frame: f is List && f.length == 4
          ? Rect.fromLTRB(n(f[0]), n(f[1]), n(f[2]), n(f[3]))
          : null,
      sleeve: hexColor(raw['sleeve']),
    );
  }
}
