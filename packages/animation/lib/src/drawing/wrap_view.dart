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

  @override
  State<_WrapView> createState() => _WrapViewState();
}

class _WrapViewState extends State<_WrapView> {
  /// The griddle side as the outside of a thin, lightly toasted crepe:
  /// paler and less yellow, with its browned spots kept.
  static const _toasted = ColorFilter.matrix([
    0.797, 0.275, 0.028, 0, -20, //
    0.082, 0.990, 0.028, 0, -20, //
    0.082, 0.275, 0.743, 0, -20, //
    0, 0, 0, 1, 0, //
  ]);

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

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      final cone = _ConeGeometry(size, widget.opening, widget.lines);
      // Everything the clips below read besides their size.
      final geometry = [size, widget.opening, ...widget.lines];
      return _grown(size, _captured(size, geometry, _wrap(cone, geometry)));
    },
  );

  /// A soft shadow: blurred, or on a phone a cheap spread (drawn once
  /// either way, in the wrap's image).
  Widget _soft(double sigma, Widget child) => widget.lite
      ? spreadShadow(sigma, child)
      : ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: child,
        );

  /// The whole wrap: its shadow, its paper, the outside, the inner wall,
  /// and the filling between the far and the near half of the rim.
  Widget _wrap(_ConeGeometry cone, List<Object?> geometry) {
    final size = cone.size;
    final lip = cone.lip;
    final paper = widget.opening.sleeve;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Soft contact shadow under the wrap.
        Transform.translate(
          offset: Offset(size.width * 0.015, size.height * 0.03),
          child: _soft(
            8,
            ClipPath(
              clipper: _PathClip(
                (s) => cone.outline(s, paper: paper != null),
                geometry,
              ),
              child: const ColoredBox(color: Color(0x66000000)),
            ),
          ),
        ),
        if (paper != null) ...[
          ClipPath(
            clipper: _PathClip(
              (_) => Path()..addPolygon(cone.sleeve, true),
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
          _soft(
            3,
            ClipPath(
              clipper: _PathClip(
                (s) => cone.cone(s).shift(Offset(lip, lip)),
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
        _outside(cone, geometry),
        _innerWall(cone, geometry),
        // The far half of the rim goes behind the heap, the near half
        // over it.
        IgnorePointer(
          child: CustomPaint(
            painter: _RimPainter(cone.rim, lip, half: _RimHalf.back),
          ),
        ),
        ?_filling(cone, geometry),
        IgnorePointer(
          child: CustomPaint(
            painter: _RimPainter(cone.rim, lip, half: _RimHalf.front),
          ),
        ),
      ],
    );
  }

  /// The outside, round: shaded by its angle around the point (so the
  /// shade follows the walls down to it), lit from the left.
  Widget _outside(_ConeGeometry cone, List<Object?> geometry) {
    final size = cone.size;
    return ClipPath(
      clipper: _PathClip(cone.cone, geometry),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColorFiltered(
            colorFilter: _toasted,
            child: Transform.scale(scale: 1.45, child: widget.back),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: SweepGradient(
                center: cone.alignmentOf(cone.tip),
                startAngle: cone.angleAroundTip(cone.left),
                endAngle: cone.angleAroundTip(cone.right),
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
                  (cone.rim.bottom / size.height).clamp(0.0, 1.0),
                  (cone.tip.dy / size.height).clamp(0.0, 1.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The inner wall: the crepe's cooked side, lit at the rim and in shade
  /// where it goes down behind the filling.
  Widget _innerWall(_ConeGeometry cone, List<Object?> geometry) => ClipPath(
    clipper: _PathClip((_) => Path()..addOval(cone.rim), geometry),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fromRect(
          rect: cone.rim,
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

  /// [child] (a widget of the product's box) with the filling region
  /// fitted into the opening; [grow], [lift] and [flip] vary a layer.
  Widget _fitted(
    Size size,
    Widget child, {
    double grow = 1,
    double lift = 0,
    bool flip = false,
  }) => Transform(
    transform: widget.opening.filling(
      size,
      apart: widget.contents != null,
      grow: grow,
      lift: lift,
      flip: flip,
    ),
    child: SizedBox.fromSize(size: size, child: child),
  );

  /// Inside the rim: the filling below the inner wall, filling the opening
  /// to the front edge. When the product's pieces come apart from it, they
  /// are heaped into a dome that rises above the back of the rim, a second
  /// layer behind and each piece shading what lies under it (owner: a full,
  /// 3D filling). Null when a flat rim or an empty filling region has
  /// nothing to show (and would map the filling with a division by zero).
  Widget? _filling(_ConeGeometry cone, List<Object?> geometry) {
    final size = cone.size;
    final rim = cone.rim;
    final region = fractionRect(widget.opening.contents, size);
    if (rim.isEmpty || region.isEmpty) return null;
    final heap = Rect.fromLTRB(
      rim.left,
      rim.top + rim.height * 0.07,
      rim.right,
      rim.bottom + rim.height * 0.07,
    );
    Path lensShape(Size s) => Path.combine(
      PathOperation.intersect,
      Path()..addOval(rim),
      Path()..addOval(heap),
    );
    final pieces = widget.contents;
    return Stack(
      fit: StackFit.expand,
      children: [
        // The bed of the filling, level with the opening.
        ClipPath(
          clipper: _PathClip(lensShape, geometry),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _fitted(size, widget.product),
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
        if (pieces != null) _pile(cone, geometry, pieces, lensShape),
      ],
    );
  }

  /// The pile: a second, mirrored layer behind and higher in its shade,
  /// each front piece's soft shadow, the front layer, and light falling on
  /// the pieces themselves (a mound).
  Widget _pile(
    _ConeGeometry cone,
    List<Object?> geometry,
    Widget pieces,
    Path Function(Size) lensShape,
  ) {
    final size = cone.size;
    final rim = cone.rim;
    final lip = cone.lip;
    final heapBounds = Rect.fromLTRB(
      rim.left,
      rim.top - rim.height * 0.4,
      rim.right,
      rim.bottom,
    );
    // Room for the pile above the rim: wide enough that the pieces' own
    // outlines, not this shape, make the top of the heap.
    Path pileShape(Size s) => Path.combine(
      PathOperation.union,
      lensShape(s),
      // Above the rim's middle only (below it the walls hide the pile);
      // the pieces' own top edge ends it.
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
    return ClipPath(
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
              child: _fitted(
                size,
                pieces,
                grow: 0.92,
                lift: rim.height * 0.14,
                flip: true,
              ),
            ),
            Transform.translate(
              offset: Offset(lip * 0.6, lip * 1.3),
              child: _soft(
                2,
                ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Color(0x8C000000),
                    BlendMode.srcIn,
                  ),
                  // Cooked only recolours (alpha is untouched), so a
                  // shadow skips its layers.
                  child: _fitted(size, _uncooked(pieces)),
                ),
              ),
            ),
            _fitted(size, pieces),
          ],
        ),
      ),
    );
  }

  /// [wrap] as an image, inside the zoom: nothing in it changes while the
  /// last fold grows it or the steps after move, scale or turn it, so its
  /// shadows, filters and clips are drawn once (owner: the rim's hairlines
  /// may anti-alias a little differently). Sharp when grown.
  Widget _captured(Size size, List<Object?> geometry, Widget wrap) {
    final shown = _uncooked(widget.product);
    final pieces = widget.contents;
    final shownPieces = pieces == null ? null : _uncooked(pieces);
    return Still(
      scale: 1.25,
      bleed: size.width * 0.06,
      share: shown,
      opacity: widget.opacity,
      inputs: ['wrap', ...geometry, shownPieces],
      // On a phone, kept as built: not built, laid out and so captured
      // again each frame.
      child: widget.lite
          ? Kept(inputs: ['wrap', ...geometry, shown, shownPieces], child: wrap)
          : wrap,
    );
  }

  /// [content] grown into the opening's frame by the zoom: fitted to ~94%
  /// of the box, centred.
  Widget _grown(Size size, Widget content) {
    final frame = widget.opening.frame;
    final zoom = widget.zoom;
    if (frame == null || zoom <= 0) return content;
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
  }
}
