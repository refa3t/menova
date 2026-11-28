import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// Pixel ratio of the product's capture on a phone (`AnimStepInput.lite`).
const liteCaptureRatio = 1.5;

/// The repaint boundary [boundary] as an image, or null when it cannot be
/// captured (not a boundary, or not painted yet).
///
/// As sharp as a 2x screen at most: a 3x phone's full resolution costs more
/// than twice the pixels to capture and to draw every frame, unseen. A
/// [lite] capture (a phone) is at [liteCaptureRatio]: the product moves,
/// shrinks and is recoloured all along, so the difference does not show,
/// while the capture (on the tap's frame) and every frame cost less.
ui.Image? captureBoundary(
  RenderObject? boundary, {
  required double devicePixelRatio,
  required bool lite,
}) {
  if (boundary is! RenderRepaintBoundary) return null;
  try {
    return boundary.toImageSync(
      pixelRatio: min(devicePixelRatio, lite ? liteCaptureRatio : 2),
    );
  } on Object {
    return null;
  }
}
