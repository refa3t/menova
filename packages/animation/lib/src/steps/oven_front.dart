/// Where the slide-into-oven step's oven stands and the shape of its
/// opening.
library;

import 'dart:math';

import 'package:flutter/widgets.dart';

/// Where the oven's front wall and its arched opening sit, from the product
/// in front of it (centre and radius): the wall's bottom edge (the mouth)
/// is that product's top edge, the opening is centred above it.
@immutable
class OvenFront {
  OvenFront({
    required Offset center,
    required double radius,
    required double archWidth,
  }) : frontCenter = center,
       mouthY = center.dy - radius,
       arch = Rect.fromLTRB(
         center.dx - radius * archWidth,
         center.dy - radius - radius * archWidth * 1.6,
         center.dx + radius * archWidth,
         center.dy - radius,
       ),
       wall = Rect.fromLTRB(
         center.dx - radius * 1.7,
         center.dy - radius - radius * archWidth * 1.6 - radius * 0.55,
         center.dx + radius * 1.7,
         center.dy - radius,
       );

  /// Where the product's centre stands in front of the oven.
  final Offset frontCenter;

  final double mouthY;

  /// The opening's bounds: a round top over straight sides.
  final Rect arch;

  /// The front wall's bounds.
  final Rect wall;

  /// Where the product's centre rests inside, on the oven floor.
  Offset get insideCenter =>
      Offset(arch.center.dx, arch.bottom - arch.height * 0.36);

  /// The opening's outline.
  Path archPath() => archOutline(arch.size, arch.topLeft);
}

/// The opening's outline in a box of [size] at [at]: a round top over
/// straight sides.
Path archOutline(Size size, [Offset at = Offset.zero]) {
  final w = size.width, h = size.height;
  final top = min(w / 2, h);
  return Path()
    ..moveTo(at.dx, at.dy + h)
    ..lineTo(at.dx, at.dy + top)
    ..arcToPoint(
      Offset(at.dx + w, at.dy + top),
      radius: Radius.elliptical(max(w / 2, 1e-3), max(top, 1e-3)),
    )
    ..lineTo(at.dx + w, at.dy + h)
    ..close();
}

/// The opening's round top as the corners of a rounded rectangle: the same
/// outline as [archOutline].
BorderRadius archRadius(Size size) {
  final top = Radius.elliptical(
    max(size.width / 2, 1e-3),
    max(min(size.width / 2, size.height), 1e-3),
  );
  return BorderRadius.only(topLeft: top, topRight: top);
}

class ArchClip extends CustomClipper<Path> {
  const ArchClip(this.size);

  final Size size;

  @override
  Path getClip(Size s) => archOutline(s);

  @override
  bool shouldReclip(ArchClip oldClipper) => oldClipper.size != size;
}
