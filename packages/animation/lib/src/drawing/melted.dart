part of '../anim_step.dart';

/// How a product's top melts (step param `melt`): over a circle of `area`
/// (of half the box, at the largest size) the surface softens (`blur`,
/// logical pixels), takes a melted `color` (`#RRGGBB`) by `tint` (0..1) and
/// shines, and its pieces sink into it: they soften and fade by `sink`
/// (0..1), as if half covered.
@immutable
class MeltSpec {
  const MeltSpec({
    this.area = 0.74,
    this.color = const Color(0xFFF0B648),
    this.blur = 1.6,
    this.tint = 0.4,
    this.sink = 0.45,
  });

  final double area;
  final Color color;
  final double blur;
  final double tint;
  final double sink;

  static MeltSpec? from(Object? raw) {
    if (raw is! Map) return null;
    return MeltSpec(
      area: clampedParam(raw, 'area', 0.74, 0, 1),
      color: hexColor(raw['color']) ?? const Color(0xFFF0B648),
      blur: clampedParam(raw, 'blur', 1.6, 0, 8),
      tint: clampedParam(raw, 'tint', 0.4, 0, 1),
      sink: clampedParam(raw, 'sink', 0.45, 0, 1),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MeltSpec &&
      other.area == area &&
      other.color == color &&
      other.blur == blur &&
      other.tint == tint &&
      other.sink == sink;

  @override
  int get hashCode => Object.hash(area, color, blur, tint, sink);
}

/// [child] (the product) melting by [amount] in [0, 1]: inside the melt
/// circle its surface blurs and turns the melted colour, so the pieces drawn
/// in it blend into the cheese; the [contents] (its pieces alone, same box)
/// lie on top, sinking: smaller, softer and fading by the spec's `sink`.
/// Identity at 0.
class Melted extends StatelessWidget {
  const Melted({
    super.key,
    required this.amount,
    required this.spec,
    required this.child,
    this.contents,
    this.baseScale = 1,
    this.gloss = 0,
  });

  final double amount;
  final MeltSpec spec;
  final Widget child;
  final Widget? contents;
  final double baseScale;

  /// Phase of a slow drifting shine, in [0, 1).
  final double gloss;

  @override
  Widget build(BuildContext context) {
    final a = amount.isFinite ? amount.clamp(0.0, 1.0) : 1.0;
    if (a == 0) return child;
    final area = (spec.area * (baseScale.isFinite ? baseScale : 1)).clamp(
      0.0,
      1.0,
    );
    final sigma = spec.blur * a;
    final pieces = contents;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest.isFinite ? box.biggest : Size.zero;
        final r = size.shortestSide / 2 * area;
        final circle = Rect.fromCircle(
          center: size.center(Offset.zero),
          radius: r,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            if (r > 0) ...[
              // The melted surface: the same product, softened.
              if (sigma > 0.05)
                ClipPath(
                  clipper: _CircleClip(circle),
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(
                      sigmaX: sigma,
                      sigmaY: sigma,
                    ),
                    child: child,
                  ),
                ),
              // Melted cheese running over everything inside the pan.
              CustomPaint(
                painter: _MeltPainter(
                  circle: circle,
                  color: spec.color,
                  tint: spec.tint * a,
                  gloss: gloss,
                ),
              ),
            ],
            // The pieces, sinking into it.
            if (pieces != null)
              Opacity(
                opacity: (1 - spec.sink * a).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 1 - 0.04 * a,
                  child: sigma > 0.05
                      ? ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                            sigmaX: sigma * 0.4,
                            sigmaY: sigma * 0.4,
                          ),
                          child: pieces,
                        )
                      : pieces,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// For a phone's GPU ([AnimStepInput.lite]): [product] fully baked
/// ([Cooked] at [saturation]) and, with a [melt], fully melted with its
/// [contents] sunk in, painted once into an image and that image drawn from
/// then on, so its blurs, colour filter and shader masks cost once, not
/// every frame. Steps crossfade to it ([opacity], drawn by the image
/// without a layer) instead of baking and melting it frame by frame.
///
/// [share] (the step input's product) lets every step of a sequence use one
/// capture of the same look.
class LiteBaked extends StatelessWidget {
  const LiteBaked({
    super.key,
    required this.product,
    required this.share,
    this.saturation = 1.45,
    this.melt,
    this.contents,
    this.baseScale = 1,
    this.opacity = 1,
  });

  final Widget product;
  final Object share;
  final double saturation;
  final MeltSpec? melt;
  final Widget? contents;
  final double baseScale;

  /// How opaque its image is drawn (changing it does not paint it again).
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final inputs = <Object?>[
      'liteBaked',
      saturation,
      melt,
      melt == null ? null : baseScale,
      melt != null && contents != null,
    ];
    final spec = melt;
    final baked = Cooked(amount: 1, saturation: saturation, child: product);
    // At most a 2x screen's sharpness, like the product's own snapshot.
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    return Still(
      scale: dpr > 2 ? 2 / dpr : 1,
      share: share,
      inputs: inputs,
      opacity: opacity,
      child: Kept(
        inputs: inputs,
        child: spec == null
            ? baked
            : Melted(
                amount: 1,
                spec: spec,
                baseScale: baseScale,
                contents: contents,
                child: baked,
              ),
      ),
    );
  }
}

class _CircleClip extends CustomClipper<Path> {
  const _CircleClip(this.circle);

  final Rect circle;

  @override
  Path getClip(Size size) => Path()..addOval(circle);

  @override
  bool shouldReclip(_CircleClip oldClipper) => oldClipper.circle != circle;
}

class _MeltPainter extends CustomPainter {
  _MeltPainter({
    required this.circle,
    required this.color,
    required this.tint,
    required this.gloss,
  });

  final Rect circle;
  final Color color;
  final double tint;
  final double gloss;

  @override
  void paint(Canvas canvas, Size size) {
    if (circle.isEmpty || tint <= 0) return;
    canvas.drawOval(
      circle,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: tint),
            color.withValues(alpha: tint * 0.85),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.8, 1],
        ).createShader(circle),
    );
    // A soft shine drifting across the melted top.
    final g = gloss * 2 * pi;
    canvas.drawOval(
      circle,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-0.35 + 0.15 * sin(g), -0.4 + 0.1 * cos(g)),
          radius: 0.45,
          colors: [
            const Color(0xFFFFF6DC).withValues(alpha: 0.35 * tint / 0.4),
            const Color(0x00FFF6DC),
          ],
        ).createShader(circle),
    );
  }

  @override
  bool shouldRepaint(_MeltPainter old) =>
      old.circle != circle ||
      old.color != color ||
      old.tint != tint ||
      old.gloss != gloss;
}
