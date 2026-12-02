/// What the slide-into-oven step paints in code: the oven's inside and
/// front wall, and the bubbles on a baking product.
library;

import 'dart:math';

import 'package:flutter/widgets.dart';

import 'oven_front.dart';

/// [c] at [opacity] of its own alpha.
Color fade(Color c, double opacity) =>
    c.withValues(alpha: (c.a * opacity).clamp(0.0, 1.0));

/// The inside of the opening: a dark chamber, warmer at the floor, flames
/// along the back and a glow that breathes.
class OvenInsidePainter extends CustomPainter {
  OvenInsidePainter({
    required this.geo,
    required this.opacity,
    required this.glow,
    required this.flicker,
    this.lite = false,
  });

  final OvenFront geo;
  final double opacity;
  final double glow;
  final double flicker;

  /// Cut by a rounded rectangle (the same outline) instead of a path.
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final arch = geo.arch;
    if (arch.isEmpty) return;
    canvas.save();
    if (lite) {
      canvas.clipRRect(archRadius(arch.size).toRRect(arch));
    } else {
      canvas.clipPath(geo.archPath());
    }
    canvas.drawRect(
      arch,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            fade(const Color(0xFF120906), opacity),
            fade(const Color(0xFF3A1A0A), opacity),
          ],
        ).createShader(arch),
    );
    // Flames along the back (the upper part of the opening).
    final rng = Random(7);
    const n = 7;
    for (var i = 0; i < n; i++) {
      final x = arch.left + arch.width * (i + 0.5) / n;
      final h =
          arch.height *
          0.34 *
          (0.7 + 0.3 * sin(flicker * 2 * pi * (2.2 + rng.nextDouble()) + i));
      final w = arch.width / n * 1.1;
      final base = arch.top + arch.height * 0.62;
      final flame = Path()
        ..moveTo(x - w / 2, base)
        ..quadraticBezierTo(x - w / 2, base - h * 0.5, x, base - h)
        ..quadraticBezierTo(x + w / 2, base - h * 0.5, x + w / 2, base)
        ..close();
      canvas.drawPath(
        flame,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              fade(const Color(0xFFFFD27A), opacity * glow),
              fade(const Color(0xFFFF7A1A), opacity * glow),
              fade(const Color(0x00FF3A00), opacity),
            ],
          ).createShader(Rect.fromLTWH(x - w / 2, base - h, w, max(h, 1e-3))),
      );
    }
    // The warm glow.
    canvas.drawRect(
      arch,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.3),
          radius: 0.9,
          colors: [
            fade(const Color(0xFFFF7A1A), opacity * glow * 0.55),
            fade(const Color(0x00FF7A1A), opacity),
          ],
        ).createShader(arch),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(OvenInsidePainter old) =>
      old.geo.arch != geo.arch ||
      old.opacity != opacity ||
      old.glow != glow ||
      old.flicker != flicker ||
      old.lite != lite;
}

/// The oven's front wall: brick, domed on top, with the arched opening cut
/// out, its stone arch lit by the fire inside.
class OvenWallPainter extends CustomPainter {
  OvenWallPainter({
    required this.geo,
    required this.opacity,
    required this.glow,
    this.origin = Offset.zero,
  });

  final OvenFront geo;
  final double opacity;
  final double glow;

  /// Where its canvas starts, in the overlay's coordinates (the geometry's).
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final wall = geo.wall;
    if (wall.isEmpty) return;
    if (origin != Offset.zero) {
      canvas.save();
      canvas.translate(-origin.dx, -origin.dy);
      _paint(canvas);
      canvas.restore();
    } else {
      _paint(canvas);
    }
  }

  void _paint(Canvas canvas) {
    final wall = geo.wall;
    final dome = RRect.fromRectAndCorners(
      wall,
      topLeft: Radius.circular(wall.width * 0.45),
      topRight: Radius.circular(wall.width * 0.45),
    );
    final front = Path.combine(
      PathOperation.difference,
      Path()..addRRect(dome),
      geo.archPath(),
    );
    canvas.save();
    canvas.clipPath(front);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            fade(const Color(0xFF5A2A18), opacity),
            fade(const Color(0xFF8A3E22), opacity),
          ],
        ).createShader(wall),
    );
    // Brick courses.
    final mortar = Paint()
      ..color = fade(const Color(0xFF3A1C10), opacity)
      ..strokeWidth = max(1, wall.height / 90);
    final row = max(wall.height / 9, 2.0);
    final brick = row * 2.2;
    var k = 0;
    for (var y = wall.bottom; y > wall.top; y -= row, k++) {
      canvas.drawLine(Offset(wall.left, y), Offset(wall.right, y), mortar);
      for (
        var x = wall.left + (k.isOdd ? brick / 2 : 0);
        x < wall.right;
        x += brick
      ) {
        canvas.drawLine(Offset(x, y), Offset(x, y - row), mortar);
      }
    }
    // Firelight on the wall around the opening.
    canvas.drawRect(
      wall,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(
            0,
            ((geo.arch.center.dy - wall.center.dy) / (wall.height / 2)).clamp(
              -1.0,
              1.0,
            ),
          ),
          radius: 0.8,
          colors: [
            fade(const Color(0xFFFF8A2A), opacity * glow * 0.35),
            fade(const Color(0x00FF8A2A), opacity),
          ],
        ).createShader(wall),
    );
    canvas.restore();
    // The stone arch round the opening.
    canvas.drawPath(
      geo.archPath(),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(geo.arch.width * 0.07, 1)
        ..color = fade(const Color(0xFFB98A62), opacity),
    );
    // The mouth's lip, where the product slides in.
    canvas.drawLine(
      Offset(geo.arch.left, geo.mouthY),
      Offset(geo.arch.right, geo.mouthY),
      Paint()
        ..strokeWidth = max(geo.arch.width * 0.05, 1)
        ..color = fade(const Color(0xFF6E5038), opacity),
    );
  }

  @override
  bool shouldRepaint(OvenWallPainter old) =>
      old.geo.wall != geo.wall ||
      old.geo.arch != geo.arch ||
      old.opacity != opacity ||
      old.glow != glow ||
      old.origin != origin;
}

/// Bubbles rising and popping on a baking product (melted cheese), spread
/// over [area] of its radius; deterministic, and still at phase 0.
class BubblesPainter extends CustomPainter {
  BubblesPainter({
    required this.count,
    required this.area,
    required this.phase,
    required this.amount,
  });

  final int count;
  final double area;
  final double phase;
  final double amount;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    if (r <= 0 || amount <= 0) return;
    final c = size.center(Offset.zero);
    final rng = Random(31);
    for (var i = 0; i < count; i++) {
      final d = sqrt(rng.nextDouble()) * area * r;
      final a = rng.nextDouble() * 2 * pi;
      final period = 0.8 + rng.nextDouble() * 0.9;
      final life = ((phase + rng.nextDouble() * period) % period) / period;
      // Grows, then pops.
      final grow = life < 0.8 ? life / 0.8 : 1 - (life - 0.8) / 0.2;
      final br = r * (0.025 + 0.035 * rng.nextDouble()) * grow;
      if (br <= 0.2) continue;
      final at = c + Offset(cos(a), sin(a)) * d;
      canvas.drawCircle(
        at,
        br,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(br * 0.35, 0.5)
          ..color = const Color(0xFF8A4A16).withValues(alpha: 0.35 * amount),
      );
      canvas.drawCircle(
        at - Offset(br * 0.3, br * 0.3),
        br * 0.35,
        Paint()
          ..color = const Color(0xFFFFF2C8).withValues(alpha: 0.6 * amount),
      );
    }
  }

  @override
  bool shouldRepaint(BubblesPainter old) =>
      old.count != count ||
      old.area != area ||
      old.phase != phase ||
      old.amount != amount;
}
