/// The filling of a folding product: how its pieces move as the sides fold
/// over them (pushed into the middle, then heaped into a wrap's opening),
/// and the clips a fold cuts the product with.
library;

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../anim_step.dart';
import '../support.dart';

/// The last fold, in its own time (not eased): the filling heaps up into
/// the wrap's opening from [_heapFrom] and is the finished heap at
/// [_heapTo], while the folding side lands.
const _heapFrom = 0.4;
const _heapTo = 0.68;

/// How tight the pieces a side pushes along bunch up ahead of its edge
/// (fraction of the width they were spread over).
const _bunch = 0.75;

/// The product's pieces ([pieces], the product's box) under the folding
/// sides, which are drawn over them: the pieces on a side go with it
/// (drawn with the product) and end inside, under it; as a side comes
/// down past upright it covers a band beside its crease, and the pieces
/// there are pushed ahead of its edge into the middle, bunched up and
/// rising a little, so the uncovered middle gathers into a pile. Over the
/// last fold all of it rises into the finished wrap's heap
/// ([WrapOpening.filling]), coming out from under the sides, its back
/// layer showing as it goes.
Widget? foldFilling(
  Widget pieces,
  List<FoldLine> lines,
  int stage,
  double t,
  double time,
  WrapOpening? opening,
  Size size, {
  Widget Function(double opacity)? fade,
  Widget Function(double opacity)? fadeShaded,
}) {
  if (size.isEmpty) return null;
  final region = opening?.contents;
  final heaped =
      stage == lines.length &&
      opening != null &&
      !region!.isEmpty &&
      !opening.ellipse.isEmpty;
  final h = heaped ? interval(time, _heapFrom, _heapTo, Curves.easeInOut) : 0.0;
  final active = lines.take(stage).toList();
  // The pieces on a side that is folding or folded go with it.
  Widget layer = ClipPath(clipper: RestClip(active), child: pieces);
  final radius = size.shortestSide / 2;
  for (var i = 0; i < active.length; i++) {
    final line = active[i];
    final angle = i < stage - 1 ? pi : pi * t;
    if (angle <= pi / 2) continue;
    final pa = fractionOffset(line.a, size);
    final d = fractionOffset(line.b, size) - pa;
    if (d.distance < 1e-9) continue;
    final n = Offset(d.dy, -d.dx) / d.distance; // towards the folding side
    final c0 = size.center(Offset.zero) - pa;
    // How far the side reaches from its crease (the product is round).
    final width = radius + c0.dx * n.dx + c0.dy * n.dy;
    if (width <= 0) continue;
    // The band the side covers now (seen from above), a little short of
    // its edge; given back as the heap takes the pieces.
    final band = width * 0.9 * -cos(angle) * (1 - h);
    if (band <= 0.5) continue;
    // A piece at depth x (0..band) under the side slides out ahead of
    // the edge, to band + bunch * x: over the pieces there, packed.
    final push = Matrix4.translationValues(
      0,
      -size.height * 0.02 * band / width,
      0,
    )..multiply(_alongNormal(pa, n, _bunch, -band));
    layer = Stack(
      fit: StackFit.expand,
      children: [
        ClipPath(clipper: _BandClip(line, band, outside: true), child: layer),
        Transform(
          transform: push,
          child: ClipPath(clipper: _BandClip(line, band), child: layer),
        ),
      ],
    );
  }
  if (h <= 0) return layer;
  final o = opening!;
  final heap = o.filling(size);
  final lifted = Matrix4.identity();
  final m = heap.storage, l = lifted.storage;
  for (var k = 0; k < 16; k++) {
    l[k] = l[k] + (m[k] - l[k]) * h;
  }
  return Stack(
    fit: StackFit.expand,
    children: [
      // The heap's second layer, behind and higher in its shade.
      if (fadeShaded != null)
        Transform(
          transform: o.filling(
            size,
            grow: 0.92,
            lift: o.ellipse.height * size.height * 0.14,
            flip: true,
          ),
          child: fadeShaded(interval(h, 0.4, 1)),
        )
      else
        Opacity(
          opacity: interval(h, 0.4, 1),
          child: Transform(
            transform: o.filling(
              size,
              grow: 0.92,
              lift: o.ellipse.height * size.height * 0.14,
              flip: true,
            ),
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Color(0x47000000),
                BlendMode.srcATop,
              ),
              child: pieces,
            ),
          ),
        ),
      Transform(
        transform: lifted,
        child: Stack(
          fit: StackFit.expand,
          children: [
            layer,
            // What went inside the sides comes up into the heap too.
            if (fade != null)
              ClipPath(clipper: RestClip(active, invert: true), child: fade(h))
            else
              Opacity(
                opacity: h,
                child: ClipPath(
                  clipper: RestClip(active, invert: true),
                  child: pieces,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// Moves every point's distance from the line through [pa] along the unit
/// normal [n] from x to `alpha * x + beta`, keeping it along the line.
Matrix4 _alongNormal(Offset pa, Offset n, double alpha, double beta) {
  final g = alpha - 1;
  final shift = beta - g * (n.dx * pa.dx + n.dy * pa.dy);
  return Matrix4(
    1 + g * n.dx * n.dx,
    g * n.dx * n.dy,
    0,
    0,
    g * n.dx * n.dy,
    1 + g * n.dy * n.dy,
    0,
    0,
    0,
    0,
    1,
    0,
    n.dx * shift,
    n.dy * shift,
    0,
    1,
  );
}

/// The product's [pieces] as the first [count] of the fold [lines] leave
/// them once folded flat (each side landed, without a finished wrap's
/// heap): what is under a side pushed ahead of its edge into the middle,
/// within the part no side took away. The frame a fold ends on, for a step
/// that goes on from the folded sheet (a roll).
class FoldedFilling extends StatelessWidget {
  const FoldedFilling({
    super.key,
    required this.pieces,
    required this.lines,
    required this.count,
  });

  final Widget pieces;
  final List<FoldLine> lines;
  final int count;

  @override
  Widget build(BuildContext context) {
    final n = count.clamp(0, lines.length);
    if (n == 0) return pieces;
    final active = lines.take(n).toList();
    return LayoutBuilder(
      builder: (context, box) {
        final layer = foldFilling(pieces, lines, n, 1, 1, null, box.biggest);
        if (layer == null) return const SizedBox.shrink();
        return ClipPath(clipper: RestClip(active), child: layer);
      },
    );
  }
}

/// The part of the product on [line]'s folding side that earlier folds left.
class MovingClip extends CustomClipper<Path> {
  const MovingClip(this.line, this.done);

  final FoldLine line;
  final List<FoldLine> done;

  @override
  Path getClip(Size size) {
    var p = line.foldingSide(size);
    for (final d in done) {
      p = Path.combine(PathOperation.difference, p, d.foldingSide(size));
    }
    return Path.combine(
      PathOperation.intersect,
      p,
      Path()..addRect(Offset.zero & size),
    );
  }

  @override
  bool shouldReclip(MovingClip oldClipper) =>
      oldClipper.line != line || !listEquals(oldClipper.done, done);
}

/// The part of the product no fold line's folding side covers (the middle).
class RestClip extends CustomClipper<Path> {
  const RestClip(this.lines, {this.invert = false, this.above});

  final List<FoldLine> lines;

  /// Only above this height (box pixels), when given.
  final double? above;

  /// The folding sides instead (within the box).
  final bool invert;

  @override
  Path getClip(Size size) {
    var keep = Path()..addRect(Offset.zero & size);
    for (final l in lines) {
      keep = Path.combine(PathOperation.difference, keep, l.foldingSide(size));
    }
    if (above case final y?) {
      keep = Path.combine(
        PathOperation.intersect,
        keep,
        Path()..addRect(Rect.fromLTRB(0, 0, size.width, y)),
      );
    }
    if (!invert) return keep;
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      keep,
    );
  }

  @override
  bool shouldReclip(RestClip oldClipper) =>
      oldClipper.invert != invert ||
      oldClipper.above != above ||
      !listEquals(oldClipper.lines, lines);
}

/// The band [depth] pixels wide on the near (not folding) side of [line],
/// beside it; or, [outside], everything but that band.
class _BandClip extends CustomClipper<Path> {
  const _BandClip(this.line, this.depth, {this.outside = false});

  final FoldLine line;
  final double depth;
  final bool outside;

  @override
  Path getClip(Size size) {
    final pa = fractionOffset(line.a, size);
    final d = fractionOffset(line.b, size) - pa;
    final box = Path()..addRect(Offset.zero & size);
    if (d.distance < 1e-9) return outside ? box : Path();
    final u = d / d.distance;
    final n = Offset(u.dy, -u.dx); // towards the folding side
    final far = size.longestSide * 4;
    final band = Path()
      ..addPolygon([
        pa - u * far,
        pa + u * far,
        pa + u * far - n * depth,
        pa - u * far - n * depth,
      ], true);
    return Path.combine(
      outside ? PathOperation.difference : PathOperation.intersect,
      box,
      band,
    );
  }

  @override
  bool shouldReclip(_BandClip oldClipper) =>
      oldClipper.line != line ||
      oldClipper.depth != depth ||
      oldClipper.outside != outside;
}
