part of '../anim_step.dart';

/// A product folded along the first [count] of [lines], seen from above
/// (P2-06): each fold lifts the part on its folding side and lays it,
/// mirrored, over the rest. The outside of a folded crepe is its back, so a
/// folded part shows [back] (same shape as the product) when given.
class Folded extends StatelessWidget {
  const Folded({
    super.key,
    required this.lines,
    required this.count,
    required this.product,
    this.back,
    this.without,
    this.opening,
    this.zoom = 1,
    this.contents,
    this.flat = false,
    this.lite = false,
    this.opacity = 1,
  });

  final List<FoldLine> lines;

  /// Drawn for a phone ([AnimStepInput.lite]): a fully folded product is
  /// one image (its shadow, rounding and creases drawn once, without blurs).
  final bool lite;

  /// How opaque a fully folded product is drawn: on an image of it ([lite])
  /// without a layer of its own.
  final double opacity;

  /// Whether a fully folded product stays a flat sheet (no wrap volume),
  /// e.g. one rolled up next.
  final bool flat;
  final int count;
  final Widget product;
  final Widget? back;

  /// The product's pieces alone, same box: a finished wrap heaps them in
  /// its opening (see [AnimStepInput.contents]); a [flat] one draws them
  /// as given (e.g. a `FoldedFilling`) over the unfolded part and under the
  /// folded sides.
  final Widget? contents;

  /// The open end of a wrap: once every line is folded, the product's
  /// contents show inside it, wrapped by the walls (a crepe cone).
  final WrapOpening? opening;

  /// A line whose folding side is left out (the part folding right now).
  final FoldLine? without;

  /// How far a finished wrap has grown into its `frame` (0 as folded, 1
  /// filling the box).
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final n = count.clamp(0, lines.length);
    if (n == 0 && without == null) return _faded(product);
    final done = lines.take(n).toList();
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        Path keep(Size s) {
          final p = _unfolded(s, done);
          final w = without;
          return w == null
              ? p
              : Path.combine(PathOperation.difference, p, w.foldingSide(s));
        }

        final layers = Stack(
          fit: StackFit.expand,
          children: [
            ClipPath(
              clipper: _PathClip(keep, [...done, without]),
              child: product,
            ),
            if (flat && contents != null) contents!,
            for (var i = 0; i < done.length; i++)
              Transform(
                transform: done[i].reflection(size),
                child: ClipPath(
                  clipper: _PathClip(
                    (s) => Path.combine(
                      PathOperation.intersect,
                      _unfolded(s, done.take(i).toList()),
                      done[i].foldingSide(s),
                    ),
                    done.take(i + 1).toList(),
                  ),
                  child: back ?? product,
                ),
              ),
          ],
        );
        if (n < lines.length || without != null || flat) {
          return _faded(layers);
        }
        if (opening case final o? when back != null) {
          return _WrapView(
            lines: done,
            opening: o,
            product: product,
            back: back!,
            zoom: zoom,
            contents: contents,
            lite: lite,
            opacity: lite ? opacity : 1,
          );
        }

        // Fully folded: the wrap keeps the outline of what was not folded
        // (folded parts tuck in, no corners stick out) and gets volume.
        final core = ClipPath(
          clipper: _PathClip((s) => _unfolded(s, done), done),
          child: layers,
        );
        if (lite) {
          final shown = switch (product) {
            final Cooked c => c.child,
            final p => p,
          };
          return Still(
            bleed: size.width * 0.06,
            share: shown,
            opacity: opacity,
            inputs: ['folded', size, ...done],
            child: Kept(
              inputs: ['folded', size, ...done, shown, back != null],
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Transform.translate(
                    offset: Offset(0, size.height * 0.025),
                    child: spreadShadow(
                      6,
                      ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          Color(0x66000000),
                          BlendMode.srcIn,
                        ),
                        child: core,
                      ),
                    ),
                  ),
                  ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: _rounding,
                    child: core,
                  ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _CreasePainter(done, lite: true),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            // Soft shadow under the wrap, so it lifts off the surface.
            Transform.translate(
              offset: Offset(0, size.height * 0.025),
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Color(0x66000000),
                    BlendMode.srcIn,
                  ),
                  child: core,
                ),
              ),
            ),
            // A rounded surface: darker at both sides, light in the middle.
            ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: _rounding,
              child: core,
            ),
            // The folded edges: a lit crease with a soft shadow beside it.
            IgnorePointer(child: CustomPaint(painter: _CreasePainter(done))),
          ],
        );
      },
    );
  }

  /// [child] at [opacity] (a layer: only a fully folded [lite] product is
  /// drawn as an image that takes it directly).
  Widget _faded(Widget child) =>
      opacity >= 1 ? child : Opacity(opacity: opacity, child: child);
}

/// A rounded surface: darker at both sides, light in the middle.
Shader _rounding(Rect bounds) => const LinearGradient(
  colors: [
    Color(0x99000000),
    Color(0x22000000),
    Color(0x33FFFFFF),
    Color(0x22000000),
    Color(0xA0000000),
  ],
  stops: [0.25, 0.38, 0.5, 0.62, 0.75],
).createShader(bounds);

/// Lit creases along fold lines, drawn only inside the folded wrap.
class _CreasePainter extends CustomPainter {
  const _CreasePainter(this.lines, {this.lite = false});

  final List<FoldLine> lines;

  /// The shadow as a wider faint stroke, without a blur.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipPath(_unfolded(size, lines));
    final shadow = lite
        ? (Paint()
            ..color = const Color(0x26000000)
            ..strokeWidth = 8)
        : (Paint()
            ..color = const Color(0x40000000)
            ..strokeWidth = 5
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    final light = Paint()
      ..color = const Color(0x8CFFF2DA)
      ..strokeWidth = 2;
    for (final l in lines) {
      final a = fractionOffset(l.a, size);
      final b = fractionOffset(l.b, size);
      final d = (b - a) / (b - a).distance;
      // Shadow just inside the fold, on the side that stays.
      final n = Offset(-d.dy, d.dx) * 4;
      // Only the lower part of the segment: the upper end is the open end
      // of the wrap, where no crease shows.
      final low = a.dy > b.dy ? a : b, high = a.dy > b.dy ? b : a;
      final end = Offset.lerp(low, high, 0.7)!;
      canvas.drawLine(low + n, end + n, shadow);
      canvas.drawLine(low, end, light);
    }
  }

  @override
  bool shouldRepaint(_CreasePainter oldDelegate) =>
      oldDelegate.lite != lite || !listEquals(oldDelegate.lines, lines);
}
