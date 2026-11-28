part of '../anim_step.dart';

/// A finished wrap with an open end, drawn to look real (owner reference
/// photo): the outside narrows from the rim to the point and is round (lit
/// from the left, in shade on the right), the rim is the crepe's thin edge,
/// and inside it the filling sits heaped below a strip of the inner wall.
/// An optional paper cone shows beside it.
class _WrapView extends StatefulWidget {
  const _WrapView({
    required this.lines,
    required this.opening,
    required this.product,
    required this.back,
    required this.zoom,
    this.contents,
    this.lite = false,
    this.opacity = 1,
  });

  final List<FoldLine> lines;
  final WrapOpening opening;
  final Widget product;
  final Widget back;
  final double zoom;
  final Widget? contents;

  /// Shadows without blurs, and the wrap kept as built (see [Folded.lite]).
  final bool lite;

  /// How opaque the wrap's image is drawn.
  final double opacity;

  /// The griddle side as the outside of a thin, lightly toasted crepe:
  /// paler and less yellow, with its browned spots kept.
  static const _toasted = ColorFilter.matrix([
    0.797, 0.275, 0.028, 0, -20, //
    0.082, 0.990, 0.028, 0, -20, //
    0.082, 0.275, 0.743, 0, -20, //
    0, 0, 0, 1, 0, //
  ]);

  /// Where the last two folds cross (the point of the cone); without two
  /// lines, the bottom of the frame.
  Offset _tip(Size size) {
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

  @override
  State<_WrapView> createState() => _WrapViewState();
}

class _WrapViewState extends State<_WrapView> {
  /// The heap's light for [_lightFor], kept while that stays the same so a
  /// rebuild with the same geometry does not mark it for repaint.
  ShaderCallback? _light;
  Rect? _lightFor;

  ShaderCallback _pileLight(Rect bounds) {
    if (_light == null || _lightFor != bounds) {
      _lightFor = bounds;
      _light = (_) => _pileGradient.createShader(bounds);
    }
    return _light!;
  }

  static const _pileGradient = RadialGradient(
    center: Alignment(0, -0.3),
    radius: 0.78,
    colors: [
      Color(0x29FFFFFF),
      Color(0x00FFFFFF),
      Color(0x00000000),
      Color(0x61000000),
    ],
    stops: [0, 0.4, 0.68, 1],
    transform: _StretchToBounds(),
  );

  /// What a silhouette is drawn from: [Cooked] only recolours (alpha is
  /// untouched), so a shadow skips its layers.
  static Widget _silhouette(Widget w) => w is Cooked ? w.child : w;

  @override
  Widget build(BuildContext context) {
    final _WrapView(:opening, :product, :back, :zoom, :contents, :lite) =
        widget;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        // Everything the clips below read besides their size.
        final geometry = [size, opening, ...widget.lines];
        Alignment at(Offset p) =>
            Alignment(p.dx / size.width * 2 - 1, p.dy / size.height * 2 - 1);
        // Clockwise angle of [p] around the point, in [0, 2pi).
        double around(Offset p, Offset centre) {
          final a = atan2(p.dy - centre.dy, p.dx - centre.dx);
          return a < 0 ? a + 2 * pi : a;
        }

        // A soft shadow: blurred, or on a phone a cheap spread (drawn once
        // either way, in the image below).
        Widget soft(double sigma, Widget child) => lite
            ? spreadShadow(sigma, child)
            : ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: child,
              );

        final rim = fractionRect(opening.ellipse, size);
        final lip = size.width * 0.008; // the crepe's own thickness
        // Silhouette: the rim, and the walls running straight from the
        // rim's sides (tangent) down to the point where the folds meet.
        final tip = widget._tip(size);
        final edge = rim.inflate(lip);
        final (left, right) = _WrapView._tangents(edge, tip);
        Path cone(Size s) => Path.combine(
          PathOperation.union,
          Path()..addOval(edge),
          Path()..addPolygon([tip, left, right], true),
        );

        // The paper cone: wider than the wrap and cut on a slant, so its
        // corners stand out beside the rim and its edges along the walls.
        final paper = opening.sleeve;
        final sleeve = [
          tip + Offset(0, lip * 2),
          Offset(
            edge.left - edge.width * 0.08,
            edge.center.dy + edge.height * 0.12,
          ),
          Offset(
            edge.right + edge.width * 0.11,
            edge.center.dy - edge.height * 0.1,
          ),
        ];
        Path outline(Size s) => paper == null
            ? cone(s)
            : Path.combine(
                PathOperation.union,
                cone(s),
                Path()..addPolygon(sleeve, true),
              );

        // The outside, round: shaded by its angle around the point (so the
        // shade follows the walls down to it), lit from the left.
        final body = ClipPath(
          clipper: _PathClip(cone, geometry),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColorFiltered(
                colorFilter: _WrapView._toasted,
                child: Transform.scale(scale: 1.45, child: back),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: SweepGradient(
                    center: at(tip),
                    startAngle: around(left, tip),
                    endAngle: around(right, tip),
                    colors: const [
                      Color(0x59000000),
                      Color(0x0A000000),
                      Color(0x1FFFF3DC),
                      Color(0x00000000),
                      Color(0x47000000),
                      Color(0x80000000),
                    ],
                    stops: const [0, 0.1, 0.3, 0.52, 0.85, 1],
                  ),
                ),
              ),
              // A little darker where it is folded tight, near the point.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [
                      Color(0x00000000),
                      Color(0x00000000),
                      Color(0x38000000),
                    ],
                    stops: [
                      0,
                      (rim.bottom / size.height).clamp(0.0, 1.0),
                      (tip.dy / size.height).clamp(0.0, 1.0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

        // Inside the rim: a strip of the inner wall at the back, and the
        // filling below it, filling the opening to the front edge. When the
        // product's pieces come apart from it, they are heaped into a dome
        // that rises above the back of the rim, a second layer behind and
        // each piece shading what lies under it (owner: a full, 3D filling).
        final pieces = contents;
        final heap = Rect.fromLTRB(
          rim.left,
          rim.top + rim.height * 0.07,
          rim.right,
          rim.bottom + rim.height * 0.07,
        );
        final region = fractionRect(opening.contents, size);
        // [child] (a widget of the product's box) with the filling region
        // fitted into the opening; [grow], [lift] and [flip] vary a layer.
        Widget fitted(
          Widget child, {
          double grow = 1,
          double lift = 0,
          bool flip = false,
        }) => Transform(
          transform: opening.filling(
            size,
            apart: pieces != null,
            grow: grow,
            lift: lift,
            flip: flip,
          ),
          child: SizedBox.fromSize(size: size, child: child),
        );

        // The inner wall: the crepe's cooked side, lit at the rim and in
        // shade where it goes down behind the filling.
        final wall = ClipPath(
          clipper: _PathClip((_) => Path()..addOval(rim), geometry),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fromRect(
                rect: rim,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFDCC08E), Color(0xFFA27A4A)],
                      stops: [0, 0.25],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        final heapBounds = Rect.fromLTRB(
          rim.left,
          rim.top - rim.height * 0.4,
          rim.right,
          rim.bottom,
        );
        Path lensShape(Size s) => Path.combine(
          PathOperation.intersect,
          Path()..addOval(rim),
          Path()..addOval(heap),
        );
        // Room for the pile above the rim: wide enough that the pieces'
        // own outlines, not this shape, make the top of the heap.
        Path pileShape(Size s) => Path.combine(
          PathOperation.union,
          lensShape(s),
          // Above the rim's middle only (below it the walls hide the
          // pile); the pieces' own top edge ends it.
          Path.combine(
            PathOperation.intersect,
            // A mound: narrower towards the top, so its sides curve in.
            Path()..addOval(
              Rect.fromCenter(
                center: rim.center + Offset(0, rim.height * 0.2),
                width: rim.width * 0.98,
                height: rim.height * 2.2,
              ),
            ),
            Path()..addRect(
              Rect.fromLTRB(-s.width, -s.height, 2 * s.width, rim.center.dy),
            ),
          ),
        );
        // A flat rim or an empty filling region has nothing to show (and
        // would map the filling with a division by zero).
        final filling = rim.isEmpty || region.isEmpty
            ? null
            : Stack(
                fit: StackFit.expand,
                children: [
                  // The bed of the filling, level with the opening.
                  ClipPath(
                    clipper: _PathClip(lensShape, geometry),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        fitted(product),
                        // Lit on top, falling away into shade at the sides, under
                        // the back wall and towards the front edge.
                        Positioned.fromRect(
                          rect: heap,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0x4D000000),
                                  Color(0x00000000),
                                  Color(0x14FFFFFF),
                                  Color(0x00000000),
                                  Color(0x5C000000),
                                ],
                                stops: [0, 0.16, 0.4, 0.76, 1],
                              ),
                            ),
                          ),
                        ),
                        Positioned.fromRect(
                          rect: heap,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x73000000),
                                  Color(0x00000000),
                                  Color(0x00000000),
                                  Color(0x2E000000),
                                ],
                                stops: [0, 0.24, 0.8, 1],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (pieces != null)
                    // The pile: a second, mirrored layer behind and higher in its
                    // shade, each front piece's soft shadow, the front layer, and
                    // light falling on the pieces themselves (a mound).
                    ClipPath(
                      clipper: _PathClip(pileShape, geometry),
                      child: ShaderMask(
                        blendMode: BlendMode.srcATop,
                        shaderCallback: _pileLight(heapBounds),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColorFiltered(
                              colorFilter: const ColorFilter.mode(
                                Color(0x47000000),
                                BlendMode.srcATop,
                              ),
                              child: fitted(
                                pieces,
                                grow: 0.92,
                                lift: rim.height * 0.14,
                                flip: true,
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(lip * 0.6, lip * 1.3),
                              child: soft(
                                2,
                                ColorFiltered(
                                  colorFilter: const ColorFilter.mode(
                                    Color(0x8C000000),
                                    BlendMode.srcIn,
                                  ),
                                  child: fitted(_silhouette(pieces)),
                                ),
                              ),
                            ),
                            fitted(pieces),
                          ],
                        ),
                      ),
                    ),
                ],
              );

        final wrap = Stack(
          fit: StackFit.expand,
          children: [
            // Soft contact shadow under the wrap.
            Transform.translate(
              offset: Offset(size.width * 0.015, size.height * 0.03),
              child: soft(
                8,
                ClipPath(
                  clipper: _PathClip(outline, geometry),
                  child: const ColoredBox(color: Color(0x66000000)),
                ),
              ),
            ),
            if (paper != null) ...[
              ClipPath(
                clipper: _PathClip(
                  (_) => Path()..addPolygon(sleeve, true),
                  geometry,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color.lerp(paper, const Color(0xFFFFFFFF), 0.12)!,
                        paper,
                        Color.lerp(paper, const Color(0xFF000000), 0.45)!,
                      ],
                      stops: const [0.15, 0.5, 0.85],
                    ),
                  ),
                ),
              ),
              // The wrap's shade on the paper beside it.
              soft(
                3,
                ClipPath(
                  clipper: _PathClip(
                    (s) => cone(s).shift(Offset(lip, lip)),
                    geometry,
                  ),
                  // As faint as the paper while it shows.
                  child: ColoredBox(
                    color: const Color(
                      0x80000000,
                    ).withValues(alpha: 0x80 / 0xFF * paper.a),
                  ),
                ),
              ),
            ],
            body,
            wall,
            // The far half of the rim goes behind the heap, the near half
            // over it.
            IgnorePointer(
              child: CustomPaint(
                painter: _RimPainter(rim, lip, half: _RimHalf.back),
              ),
            ),
            ?filling,
            IgnorePointer(
              child: CustomPaint(
                painter: _RimPainter(rim, lip, half: _RimHalf.front),
              ),
            ),
          ],
        );

        // An image, inside the zoom: nothing in it changes while the last
        // fold grows it or the steps after move, scale or turn it, so its
        // shadows, filters and clips are drawn once (owner: the rim's
        // hairlines may anti-alias a little differently). Sharp when grown.
        final shown = product is Cooked ? product.child : product;
        final shownPieces = pieces is Cooked ? pieces.child : pieces;
        final content = Still(
          scale: 1.25,
          bleed: size.width * 0.06,
          share: shown,
          opacity: widget.opacity,
          inputs: ['wrap', ...geometry, shownPieces],
          // On a phone, kept as built: not built, laid out and so captured
          // again each frame.
          child: lite
              ? Kept(
                  inputs: ['wrap', ...geometry, shown, shownPieces],
                  child: wrap,
                )
              : wrap,
        );

        final frame = opening.frame;
        if (frame == null || zoom <= 0) return content;
        // Grow into the frame: fit it to ~94% of the box, centred.
        final f = fractionRect(frame, size);
        if (f.isEmpty) return content;
        final fit = min(size.width / f.width, size.height / f.height) * 0.94;
        final k = 1 + (fit - 1) * zoom;
        final centre = Offset.lerp(f.center, size.center(Offset.zero), zoom)!;
        return Transform(
          transform: Matrix4.identity()
            ..translateByDouble(
              centre.dx - f.center.dx * k,
              centre.dy - f.center.dy * k,
              0,
              1,
            )
            ..scaleByDouble(k, k, 1, 1),
          child: content,
        );
      },
    );
  }
}

/// The rim: the crepe's thin cut edge, a little lighter than the walls
/// (their texture shows through), toasted darker on its outer side. [half]
/// draws only the far or the near half, so a heaped filling can sit
/// between them.
class _RimPainter extends CustomPainter {
  const _RimPainter(this.rim, this.lip, {this.half});

  final Rect rim;
  final double lip;
  final _RimHalf? half;

  @override
  void paint(Canvas canvas, Size size) {
    void ring(Rect r, Paint p) => switch (half) {
      null => canvas.drawOval(r, p),
      _RimHalf.back => canvas.drawArc(r, pi, pi, false, p),
      _RimHalf.front => canvas.drawArc(r, 0, pi, false, p),
    };
    ring(
      rim.inflate(lip / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lip
        ..color = const Color(0x40FFF1D6),
    );
    ring(
      rim.inflate(lip),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x598A5A2B),
    );
    // Where the inner wall goes down.
    ring(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x403A2410),
    );
  }

  @override
  bool shouldRepaint(_RimPainter oldDelegate) =>
      oldDelegate.rim != rim ||
      oldDelegate.lip != lip ||
      oldDelegate.half != half;
}

enum _RimHalf { back, front }

/// Stretches a radial gradient across its bounds, so its circle becomes
/// the ellipse the bounds hold (a wide mound, not a round spot).
class _StretchToBounds extends GradientTransform {
  const _StretchToBounds();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    if (bounds.isEmpty) return Matrix4.identity();
    final c = bounds.center;
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(bounds.width / bounds.height, 1, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}
