/// Helpers shared by the steps and the shapes they draw. Not exported: the
/// engine's public API is `animation.dart`.
library;

import 'package:flutter/widgets.dart';

/// The colour every step darkens the screen behind the product with.
const scrimColor = Color(0xFF0B0705);

/// A `#RRGGBB` step param as an opaque colour; null when it is not one.
Color? hexColor(Object? value) =>
    value is String && RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)
    ? Color(0xFF000000 | int.parse(value.substring(1), radix: 16))
    : null;

/// The number [key] of the step params [raw], clamped to [lo]..[hi];
/// [fallback] when it is missing or not a finite number.
double clampedParam(
  Map<Object?, Object?> raw,
  String key,
  double fallback,
  double lo,
  double hi,
) {
  final v = raw[key];
  return v is num && v.isFinite ? v.toDouble().clamp(lo, hi) : fallback;
}

/// A point given in fractions of a box (0..1 each way), in pixels of [size].
Offset fractionOffset(Offset fraction, Size size) =>
    Offset(fraction.dx * size.width, fraction.dy * size.height);

/// A rectangle given in fractions of a box (0..1 each way), in pixels of
/// [size].
Rect fractionRect(Rect fraction, Size size) => Rect.fromLTRB(
  fraction.left * size.width,
  fraction.top * size.height,
  fraction.right * size.width,
  fraction.bottom * size.height,
);

/// An image a step was given by role: kept on screen while it changes, and
/// nothing drawn when it fails to load. [opacity] is applied by the image
/// itself (no layer of its own).
Image stepImage(
  String url, {
  BoxFit? fit,
  double? width,
  double? height,
  double? opacity,
}) => Image.network(
  url,
  fit: fit,
  width: width,
  height: height,
  opacity: opacity == null ? null : AlwaysStoppedAnimation(opacity),
  gaplessPlayback: true,
  errorBuilder: (_, _, _) => const SizedBox.shrink(),
);
