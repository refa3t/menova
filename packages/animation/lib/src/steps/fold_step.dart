import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../anim_step.dart';
import '../support.dart';
import 'fold_filling.dart';

export 'fold_filling.dart' show FoldedFilling;

/// Fold (P2-06): folds the product along one of its fold `lines` (param, in
/// fractions of the product box), the line given by `stage` (1-based); the
/// earlier lines are already folded. The part on the line's folding side
/// turns about the line in 3D (perspective) and lands mirrored over the
/// rest; past 90° it shows the product's back (role `back`, FR-AN-03). The
/// cooking surface (role `surface`) stays underneath.
class FoldStep implements AnimStep {
  const FoldStep();

  /// Where Swap starts (its first frame), which the last fold ends on.
  static const _swapFromScale = 0.9;
  static const _swapDarkness = 0.35;

  /// The last fold, in its own time (not eased): once the filling has
  /// heaped up into the wrap's opening (see [foldFilling]), the finished
  /// wrap takes over ([_settleFrom]..[_settleTo]) and grows into its frame,
  /// the flat crepe and the griddle fading away under it.
  static const _settleFrom = 0.66;
  static const _settleTo = 0.74;

  @override
  Widget build(BuildContext context, AnimFrame frame, AnimStepInput input) {
    final p = input.params;
    final lines = FoldLine.listFrom(p['lines']);
    final stage = ((p['stage'] as num?)?.toInt() ?? 1)
        .clamp(1, max(1, lines.length))
        .toInt();
    final scrim = ((p['scrimMaxPct'] as num?)?.toDouble() ?? 30) / 100;
    final perspective = (p['perspective'] as num?)?.toDouble() ?? 0.0015;
    final rect = input.productRect;
    final back = backImage(input);
    // Folded on the griddle: it goes into its paper only as it is lifted
    // off to be served (the last moments of the last fold).
    final served = WrapOpening.from(p['opening']);
    final opening = served?.unwrapped;
    // On a phone, the effects that cost a pass of their own each frame
    // (filter layers, shader masks, blurs) are drawn once into images and
    // faded, with the same motion.
    final lite = input.lite;
    final baked = Cooked(amount: 1, lite: lite, child: input.product);
    if (lines.isEmpty) {
      return Stack(
        children: [Positioned.fromRect(rect: rect, child: baked)],
      );
    }
    final line = lines[stage - 1];
    final done = lines.take(stage - 1).toList();
    final active = [...done, line];
    final t = input.reduceMotion
        ? 1.0
        : Curves.easeInOutCubic.transform(frame.t);
    final angle = pi * t;
    final lift = sin(angle);
    // How far the whole wrap has come (0 flat .. 1 every fold done): its
    // volume (rounding, shadow) builds up fold by fold, up to `volume`
    // (default 1; 0 keeps a folded sheet flat, e.g. one rolled up next).
    final volume = ((p['volume'] as num?)?.toDouble() ?? 1).clamp(0.0, 1.0);
    final progress = ((stage - 1) + t) / lines.length * volume;
    // The moving part shows its front until edge-on, then the back.
    final face = angle > pi / 2 && back != null ? back : baked;
    // The finished wrap fades in over the last fold, once the filling has
    // heaped up as it shows it; not built while unseen.
    final time = input.reduceMotion ? 1.0 : frame.t;
    final finishing = stage == lines.length && opening != null;
    final settle = finishing ? interval(time, _settleFrom, _settleTo) : 0.0;
    // It then grows into its frame, the flat crepe fading away under it.
    final zoom = finishing
        ? interval(time, _settleTo, 1, Curves.easeInOut)
        : 0.0;
    // From when it starts to settle, it is lifted off the griddle.
    final lifted = finishing
        ? interval(time, _settleFrom, 1, Curves.easeInOut)
        : 0.0;
    // The pieces do not change: one image, however often a fold draws
    // them (each side's band draws them again).
    final contents = bakedContents(input);
    Widget piecesAt(double opacity) => Still(
      share: input.product,
      inputs: const ['pieces'],
      opacity: opacity,
      child: contents!,
    );
    final pieces = contents == null ? null : piecesAt(1);
    // On a phone, the pieces faded and the heap's shaded layer are the same
    // images, drawn fainter (no layers).
    Widget shadedPiecesAt(double opacity) => Still(
      share: input.product,
      inputs: const ['pieces', 'shaded'],
      opacity: opacity,
      child: Kept(
        inputs: ['pieces', 'shaded', input.product],
        child: ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0x47000000),
            BlendMode.srcATop,
          ),
          child: pieces!,
        ),
      ),
    );
    // Lifted off, it ends as Swap begins: its paper on, a little smaller
    // (Swap pops it from there) and the background as dark.
    // The paper fades in over the wrap as it was (two still images).
    final swapFrom = input.reduceMotion ? 1.0 : _swapFromScale;
    final servedScale = 1 + (swapFrom - 1) * lifted;

    final bent = lite
        ? _tintedOver(
            input,
            face,
            lift,
            (b) => _bend(line, 1).createShader(b),
            ['bent', stage, ...lines, identical(face, back)],
          )
        : ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (b) => _bend(line, lift).createShader(b),
            child: face,
          );

    // Rounding across the wrap, growing with the folds (none on a sheet
    // kept flat: no layer for it). [part] and [size] tell apart, on a
    // phone, the images of the parts it rounds.
    Widget rounded(Widget child, String part, Size size) => progress <= 0
        ? child
        : lite
        ? _tintedOver(
            input,
            child,
            progress / volume,
            (b) => _rounding(volume).createShader(b),
            ['round', part, size, stage, volume, ...lines, back != null],
          )
        : ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (b) => _rounding(progress).createShader(b),
            child: child,
          );

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: scrimColor.withValues(
              alpha: scrim + (_swapDarkness - scrim) * lifted,
            ),
          ),
        ),
        ?surfaceUnder(input, opacity: 1 - lifted),
        Positioned.fromRect(
          rect: rect,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = box.biggest;
              // Everything that is not moving in this fold.
              final resting = Folded(
                lines: lines,
                count: done.length,
                product: baked,
                back: back,
                without: line,
                lite: lite,
              );
              final movingShape = ClipPath(
                clipper: MovingClip(line, done),
                child: face,
              );
              final filling = pieces == null
                  ? null
                  : foldFilling(
                      pieces,
                      lines,
                      stage,
                      t,
                      time,
                      opening,
                      size,
                      fade: lite ? piecesAt : null,
                      fadeShaded: lite ? shadedPiecesAt : null,
                    );
              final flat = Stack(
                fit: StackFit.expand,
                children: [
                  // The wrap lifts off the surface as it takes shape.
                  Transform.translate(
                    offset: Offset(0, size.height * 0.025 * progress),
                    child: _shadowOf(
                      input,
                      back != null,
                      resting,
                      0.4 * progress,
                      6,
                      [stage, ...lines],
                    ),
                  ),
                  if (pieces == null)
                    rounded(resting, 'resting', size)
                  else ...[
                    // The unfolded part, the filling on it, then the sides
                    // folded over it.
                    rounded(
                      ClipPath(
                        clipper: RestClip([...done, line]),
                        child: baked,
                      ),
                      'rest',
                      size,
                    ),
                    if (filling != null)
                      ClipPath(clipper: RestClip(active), child: filling),
                    if (done.isNotEmpty)
                      rounded(
                        Stack(
                          fit: StackFit.expand,
                          children: [
                            for (var i = 0; i < done.length; i++)
                              Transform(
                                transform: done[i].reflection(size),
                                child: ClipPath(
                                  clipper: MovingClip(
                                    done[i],
                                    done.take(i).toList(),
                                  ),
                                  child: back ?? baked,
                                ),
                              ),
                          ],
                        ),
                        'done',
                        size,
                      ),
                  ],
                  // The lifted part casts a shadow on what is under it:
                  // its outline seen straight down, offset and soft.
                  if (lift > 0.02)
                    Transform.translate(
                      offset: Offset(size.width, size.height) * 0.02 * lift,
                      child: Transform(
                        transform: line.turn(size, angle, 0),
                        child: _shadowOf(
                          input,
                          back != null,
                          movingShape,
                          0.35 * lift,
                          5,
                          [stage, ...lines, identical(face, back)],
                        ),
                      ),
                    ),
                  // The part folding now, turning about the line.
                  Transform(
                    transform: line.turn(size, angle, perspective),
                    child: ClipPath(
                      clipper: MovingClip(line, done),
                      child: bent,
                    ),
                  ),
                  // As the heap rises, the pile comes up out of the open
                  // end, over the sides there.
                  if (filling != null &&
                      opening != null &&
                      stage == lines.length)
                    ClipPath(
                      clipper: RestClip(
                        active,
                        above: opening.ellipse.center.dy * size.height,
                      ),
                      child: filling,
                    ),
                ],
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (zoom < 1)
                    zoom > 0 ? Opacity(opacity: 1 - zoom, child: flat) : flat,
                  // The last fold closes the wrap: it settles into its
                  // finished look (outside all round, contents inside).
                  if (settle > 0)
                    _finishedWrap(
                      lines: lines,
                      baked: baked,
                      back: back,
                      opening: opening,
                      served: served,
                      pieces: pieces,
                      settle: settle,
                      lifted: lifted,
                      zoom: zoom,
                      scale: servedScale,
                      lite: lite,
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Bend: lit along the crease, darker towards the free edge, so the
  /// moving part reads as curved, not as a flat card; with it, darker as it
  /// turns away from the light by [lift]: both in one layer (each tint over
  /// the darkening; srcATop shades only its own pixels).
  static LinearGradient _bend(FoldLine line, double lift) {
    Alignment at(Offset f) => Alignment(f.dx * 2 - 1, f.dy * 2 - 1);
    final mid = (line.a + line.b) / 2;
    final dir = line.b - line.a;
    final u = dir / dir.distance;
    final towardFree = Offset(u.dy, -u.dx) * 0.45; // folding side
    final shade = Colors.black.withValues(alpha: 0.2 * lift);
    return LinearGradient(
      begin: at(mid),
      end: at(mid + towardFree),
      colors: [
        for (final c in [
          const Color(0x40FFF6E6),
          const Color(0x00000000),
          Colors.black.withValues(alpha: 0.2 + 0.25 * lift),
        ])
          Color.alphaBlend(c, shade),
      ],
      stops: const [0, 0.35, 1],
    );
  }

  /// Rounding across the wrap, at [progress] of its full strength.
  static LinearGradient _rounding(double progress) => LinearGradient(
    colors: [
      Colors.black.withValues(alpha: 0.6 * progress),
      Colors.black.withValues(alpha: 0.13 * progress),
      Colors.white.withValues(alpha: 0.2 * progress),
      Colors.black.withValues(alpha: 0.13 * progress),
      Colors.black.withValues(alpha: 0.63 * progress),
    ],
    stops: const [0.2, 0.36, 0.5, 0.64, 0.8],
  );

  /// On a phone: [child] with [tint] (srcATop, as at full strength) drawn
  /// once into an image and faded in over it by [amount]; a srcATop tint
  /// scales with its alpha, so the fade gives (nearly) the tint at
  /// [amount].
  static Widget _tintedOver(
    AnimStepInput input,
    Widget child,
    double amount,
    Shader Function(Rect) tint,
    List<Object?> inputs,
  ) => Stack(
    fit: StackFit.expand,
    children: [
      child,
      if (amount > 0)
        Still(
          share: input.product,
          opacity: amount,
          inputs: inputs,
          child: Kept(
            inputs: [...inputs, input.product],
            child: ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: tint,
              child: child,
            ),
          ),
        ),
    ],
  );

  /// A soft dark copy of [child], for shadows: blurred once (an image),
  /// its strength animated (on a phone, a spread without a blur, and its
  /// strength on the image, without a layer).
  static Widget _shadowOf(
    AnimStepInput input,
    bool hasBack,
    Widget child,
    double opacity,
    double blur,
    List<Object?> inputs,
  ) {
    final lite = input.lite;
    final dark = ColorFiltered(
      colorFilter: const ColorFilter.mode(Color(0xFF000000), BlendMode.srcIn),
      child: child,
    );
    final image = Still(
      bleed: blur * 3,
      share: input.product,
      opacity: lite ? opacity : 1,
      inputs: ['shadow', blur, ...inputs],
      // Kept, so not laid out and captured again every frame.
      child: Kept(
        inputs: ['shadow', blur, ...inputs, input.product, hasBack],
        child: lite
            ? spreadShadow(blur, dark)
            : ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: dark,
              ),
      ),
    );
    return lite
        ? image
        : Opacity(opacity: opacity.clamp(0.0, 1.0), child: image);
  }

  /// The finished wrap fading in over the last fold by [settle], lifted
  /// off to be served by [lifted] (at [scale]): the wrap as folded on the
  /// griddle ([opening]) crossfading to it in its paper ([served]) when it
  /// has one. On a phone, each wrap's image takes its opacity: no layers.
  static Widget _finishedWrap({
    required List<FoldLine> lines,
    required Widget baked,
    required Widget? back,
    required WrapOpening? opening,
    required WrapOpening? served,
    required Widget? pieces,
    required double settle,
    required double lifted,
    required double zoom,
    required double scale,
    required bool lite,
  }) {
    final paper = served?.sleeve != null;
    final looks = [
      (opening, !paper || lifted < 1 ? 1.0 : 0.0),
      (served, paper ? lifted : 0.0),
    ];
    if (lite) {
      return Transform.scale(
        scale: scale,
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final (o, shown) in looks)
              if (shown > 0)
                Folded(
                  key: ValueKey(identical(o, served)),
                  lines: lines,
                  count: lines.length,
                  product: baked,
                  back: back,
                  opening: o,
                  zoom: zoom,
                  contents: pieces,
                  lite: true,
                  opacity: settle * shown,
                ),
          ],
        ),
      );
    }
    return Opacity(
      opacity: settle,
      child: Transform.scale(
        scale: scale,
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final (o, shown) in looks)
              if (shown > 0)
                Opacity(
                  key: ValueKey(identical(o, served)),
                  opacity: shown,
                  child: Folded(
                    lines: lines,
                    count: lines.length,
                    product: baked,
                    back: back,
                    opening: o,
                    // It grows into its frame as it settles.
                    zoom: zoom,
                    contents: pieces,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
