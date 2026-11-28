import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../anim_step.dart';
import '../support.dart';
import 'oven_front.dart';
import 'oven_painters.dart';

/// Slide into oven (CLAUDE.md 5.5, OVEN.md 0 option b): an oven's front
/// wall with an arched opening appears, placed so all of it is on screen;
/// the product moves in front of it, slides up into the glowing opening
/// (smaller and tilted away, as seen through it), bakes there among the
/// flames (Cooked) while its top melts (param `melt`, see [Melted]: the
/// surface softens and turns golden, the pieces sink into it), and slides
/// back out baked and steaming to its place, ready for the next step.
///
/// Drawn in code like the Oven's minimum (OVEN.md 7), in the same colours.
/// Optional image roles, shared with the Oven: `steam` over the product once
/// out, `embers` inside the opening. Params (all optional, clamped):
/// `scrimMaxPct` (35), `saturation` (1.45), `insideScale` (0.62) and `tilt`
/// (0.6: the product's height inside, of its width), `archWidth` (0.95, of
/// the product's width in front of the oven), `shrinkTo` (0.9: its scale
/// once back, where the next step takes over), `bubbles` (0: how many
/// bubbles rise on it while it bakes, within `bubbleArea` (0.7) of its
/// radius), `melt` (none).
///
/// With [AnimStepInput.lite] (a phone's GPU) it looks the same but costs
/// less a frame: the product crossfades to its baked (and melted) look
/// painted once ([LiteBaked]) instead of being baked, blurred and tinted
/// every frame, the front wall is painted once into an image and only
/// moved, the opening is cut by a rounded rectangle instead of a path, and
/// the melted top's shine does not drift.
class SlideIntoOvenStep implements AnimStep {
  const SlideIntoOvenStep();

  /// Space kept between the oven and the screen's edges.
  static const _margin = 12.0;

  // Phases, in fractions of the step.
  static const _toFront = (0.03, 0.18), _in = (0.18, 0.32);
  static const _out = (0.7, 0.82), _back = (0.82, 0.97);

  @override
  Widget build(BuildContext context, AnimFrame frame, AnimStepInput input) =>
      LayoutBuilder(
        builder: (context, box) => _build(frame, input, box.biggest),
      );

  Widget _build(AnimFrame frame, AnimStepInput input, Size screen) {
    final t = frame.t.isFinite ? frame.t.clamp(0.0, 1.0) : 1.0;
    final p = input.params;
    double param(String k, double d, double lo, double hi) =>
        clampedParam(p, k, d, lo, hi);

    final scrimMax = param('scrimMaxPct', 35, 0, 100) / 100;
    final saturation = param('saturation', 1.45, 0, 3);
    final insideScale = param('insideScale', 0.62, 0.2, 1);
    final tilt = param('tilt', 0.6, 0.2, 1);
    final archWidth = param('archWidth', 0.95, 0.5, 1.6);
    final shrinkTo = param('shrinkTo', 0.9, 0.2, 1);
    final bubbles = param('bubbles', 0, 0, 60).round();
    final bubbleArea = param('bubbleArea', 0.7, 0, 1);
    final melt = MeltSpec.from(p['melt']);
    final still = input.reduceMotion;
    final lite = input.lite;
    final ms = frame.elapsed.inMilliseconds;
    final baseScale = input.baseScale.isFinite
        ? input.baseScale.clamp(0.0, 1.0)
        : 1.0;

    final rect = input.productRect;
    final r = rect.shortestSide / 2;
    final place = _place(rect, screen, archWidth);
    final geo = place.oven;
    // The product's scale in front of the oven (inside: insideScale of it).
    final front = r > 0 ? place.radius / r : 1.0;

    // Curves.
    double phase((double, double) span) =>
        interval(t, span.$1, span.$2, Curves.easeInOut);
    final toFront = phase(_toFront), slideIn = phase(_in);
    final slideOut = phase(_out), back = phase(_back);
    final scrim = interval(t, 0, 0.15) * scrimMax;
    final ovenIn = interval(t, 0, 0.15, Curves.easeOut);
    final oven = ovenIn * (1 - interval(t, 0.85, 1));
    final cook = interval(t, _in.$2, _out.$1, Curves.easeInOut);
    final glow =
        interval(t, 0.05, 0.3) *
        (0.75 + (still ? 0 : 0.25 * sin(ms / 1000 * 2 * pi * 1.5)));
    final steam = interval(t, _out.$2, _back.$2) * (1 - interval(t, 0.95, 1));
    final bubbling = t > _in.$2 && !still ? (ms % 1400) / 1400 : 0.0;

    final stage = geo.frontCenter;
    final inside = geo.insideCenter;
    final (Offset at, double scale) = back > 0
        ? (
            Offset.lerp(stage, rect.center, back)!,
            lerpDouble(front, shrinkTo, back)!,
          )
        : slideOut > 0
        ? (
            Offset.lerp(inside, stage, slideOut)!,
            lerpDouble(front * insideScale, front, slideOut)!,
          )
        : slideIn > 0
        ? (
            Offset.lerp(stage, inside, slideIn)!,
            lerpDouble(front, front * insideScale, slideIn)!,
          )
        : (
            Offset.lerp(rect.center, stage, toFront)!,
            lerpDouble(1, front, toFront)!,
          );
    final squash = lerpDouble(1, tilt, slideIn - slideOut)!;
    // Behind the oven's front wall only while it goes in and comes out.
    final behindWall = slideIn > 0 && slideOut < 1;
    // The front wall comes down from above as it appears.
    final drop = -place.radius * 0.6 * (1 - ovenIn);

    String? first(String role) => input.images[role]?.firstOrNull;
    final steamUrl = first('steam');
    final embersUrl = first('embers');

    Widget product = lite
        ? _liteProduct(input, cook, saturation, melt, baseScale)
        : Cooked(
            amount: cook,
            saturation: saturation,
            bubble: bubbling,
            child: input.product,
          );
    if (melt != null && !lite) {
      product = Melted(
        amount: cook,
        spec: melt,
        baseScale: baseScale,
        gloss: still ? 0 : (ms % 3000) / 3000,
        contents: bakedContents(input),
        child: product,
      );
    }
    // On a phone always in the same place in the tree, so what is painted
    // once is kept.
    if (bubbles > 0 && (cook > 0 || lite)) {
      product = Stack(
        fit: StackFit.expand,
        children: [
          product,
          CustomPaint(
            painter: BubblesPainter(
              count: bubbles,
              area: bubbleArea * baseScale,
              phase: still ? 0 : ms / 1000,
              amount: cook * (1 - slideOut),
            ),
          ),
        ],
      );
    }

    // Keyed (as the wall is) so moving behind or in front of the wall
    // keeps what is drawn, an image painted once among it.
    final moving = Positioned.fromRect(
      key: const ValueKey(_Part.product),
      rect: Rect.fromCenter(center: at, width: rect.width, height: rect.height),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(scale, scale * squash, 1),
        child: product,
      ),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: scrimColor.withValues(alpha: scrim)),
        ),
        // Inside the opening: dark, glowing, with flames at the back.
        if (oven > 0)
          Positioned.fill(
            child: Transform.translate(
              offset: Offset(0, drop),
              // Repainted every frame (the flames): kept apart.
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: OvenInsidePainter(
                    geo: geo,
                    opacity: oven,
                    glow: glow,
                    flicker: still ? 0 : ms / 1000,
                    lite: lite,
                  ),
                ),
              ),
            ),
          ),
        if (embersUrl != null && oven > 0 && !geo.arch.isEmpty)
          Positioned.fromRect(
            rect: geo.arch.shift(Offset(0, drop)),
            child: _clipArch(
              lite,
              geo.arch.size,
              stepImage(
                embersUrl,
                fit: BoxFit.cover,
                opacity: (oven * glow).clamp(0.0, 1.0),
              ),
            ),
          ),
        if (behindWall) moving,
        // The front wall: over the product while it is in the oven.
        if (oven > 0 && lite && !geo.wall.isEmpty) _liteWall(geo, oven, drop),
        if (oven > 0 && !lite)
          Positioned.fill(
            child: IgnorePointer(
              child: Transform.translate(
                offset: Offset(0, drop),
                // Painted once it has faded in, then only moved (its
                // firelight is steady, not breathing, for that reason).
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: OvenWallPainter(
                      geo: geo,
                      opacity: oven,
                      glow: 0.75,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (!behindWall) moving,
        if (steamUrl != null && steam > 0)
          Positioned.fromRect(
            rect: Rect.fromCenter(
              center: at,
              width: rect.width * scale,
              height: rect.height * scale,
            ).translate(0, -rect.height * 0.1 * steam),
            child: IgnorePointer(
              child: stepImage(
                steamUrl,
                fit: BoxFit.contain,
                opacity: steam.clamp(0.0, 1.0) * 0.8,
              ),
            ),
          ),
      ],
    );
  }

  /// The product baking, for a phone: its baked look painted once into an
  /// image, faded in over the raw product as it cooks (by the image itself,
  /// no layer). Shown faintly from the first frame, so that image is
  /// painted (its one costly frame) as "add" is pressed, not halfway
  /// through the motion. Without a melt it is [Cooked]'s own image, which
  /// the next steps (Box, Swap) share.
  static Widget _liteProduct(
    AnimStepInput input,
    double cook,
    double saturation,
    MeltSpec? melt,
    double baseScale,
  ) {
    // Invisible (no pixel of it drawn) but painted, so captured.
    final a = max(cook, 1e-3);
    if (melt == null) {
      return Cooked(
        amount: a,
        saturation: saturation,
        lite: true,
        child: input.product,
      );
    }
    final baked = LiteBaked(
      key: const ValueKey(_Part.baked),
      product: input.product,
      share: input.product,
      saturation: saturation,
      melt: melt,
      baseScale: baseScale,
      contents: bakedContents(input),
      opacity: a,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (a < 1)
          KeyedSubtree(key: const ValueKey(_Part.raw), child: input.product),
        baked,
      ],
    );
  }

  /// The front wall, for a phone: painted once into an image the size of
  /// the wall, then only moved (and faded while it appears and goes).
  static Widget _liteWall(OvenFront geo, double opacity, double drop) {
    // Room for the stone arch's stroke beyond the wall's edge.
    final bounds = geo.wall.inflate(2);
    // Faded by the image itself: no layer, nor painted again.
    final wall = Still(
      inputs: [geo.wall, geo.arch],
      opacity: opacity,
      child: CustomPaint(
        painter: OvenWallPainter(
          geo: geo,
          opacity: 1,
          glow: 0.75,
          origin: bounds.topLeft,
        ),
      ),
    );
    return Positioned.fromRect(
      key: const ValueKey(_Part.wall),
      rect: bounds.shift(Offset(0, drop)),
      child: IgnorePointer(child: wall),
    );
  }

  /// [child] cut to the opening's shape: by its path, or for a phone by the
  /// same shape as a rounded rectangle.
  static Widget _clipArch(bool lite, Size size, Widget child) => lite
      ? ClipRRect(borderRadius: archRadius(size), child: child)
      : ClipPath(clipper: ArchClip(size), child: child);

  /// The oven's front wall for a product at [productRect] on [screen].
  @visibleForTesting
  static Rect ovenBounds(
    Rect productRect,
    Size screen, {
    double archWidth = 0.95,
  }) => _place(productRect, screen, archWidth).oven.wall;

  /// Where the oven goes so that all of it, and the product in front of it,
  /// is on [screen]: as near the product as it fits, its size (the radius
  /// of the product in front of it) at most the product's.
  static ({OvenFront oven, double radius}) _place(
    Rect rect,
    Size screen,
    double archWidth,
  ) {
    final r = rect.shortestSide / 2;
    // Height of the wall above its mouth, in product radii.
    final above = archWidth * 1.6 + 0.55;
    if (!screen.isFinite || screen.isEmpty) {
      return (
        oven: OvenFront(center: rect.center, radius: r, archWidth: archWidth),
        radius: r,
      );
    }
    final w = screen.width - 2 * _margin, h = screen.height - 2 * _margin;
    final radius = max(0.0, min(r, min(w / 3.4, h / (above + 2))));
    double fit(double v, double lo, double hi) =>
        lo > hi ? (lo + hi) / 2 : v.clamp(lo, hi);
    final mouthY = fit(
      rect.top,
      _margin + above * radius,
      screen.height - _margin - 2 * radius,
    );
    final x = fit(
      rect.center.dx,
      _margin + 1.7 * radius,
      screen.width - _margin - 1.7 * radius,
    );
    return (
      oven: OvenFront(
        center: Offset(x, mouthY + radius),
        radius: radius,
        archWidth: archWidth,
      ),
      radius: radius,
    );
  }
}

/// Keys of the parts that change places in the stack.
enum _Part { product, wall, raw, baked }
