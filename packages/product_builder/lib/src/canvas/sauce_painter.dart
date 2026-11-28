import 'dart:math';

import 'package:flutter/material.dart';

import '../placement.dart';

/// Draws sauce lines as a liquid: a soft shadow on the surface beneath, a
/// rounded body (darker at its sides), and a gloss streak on the side that
/// faces the light (top left). The line swells and thins a little along its
/// length and tapers at both ends of the pour.
class SaucePainter extends CustomPainter {
  SaucePainter({
    required this.lines,
    required this.color,
    required this.width,
    required this.progress,
    required this.seed,
  });

  final List<List<({double x, double y})>> lines;
  final Color color;
  final double width;

  /// Poured fraction of each line's length (0..1).
  final double progress;
  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.width / 2;
    final w = width * half;
    if (w <= 0) return;
    final rnd = StableRandom(stableSeed(seed));
    final shadow = Paint()
      ..color = const Color(0x4D000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.35);
    final body = Paint()
      ..color = Color.lerp(color, const Color(0xFF000000), 0.3)!;
    final top = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.12);
    final gloss = Paint()
      ..color = const Color(0x8CFFFFFF)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.06);
    for (final line in lines) {
      final tube = _Tube(
        [for (final p in line) Offset(half + p.x * half, half + p.y * half)],
        width: w,
        progress: progress,
        phase: rnd.nextDouble() * 2 * pi,
      );
      if (tube.isEmpty) continue;
      canvas
        ..drawPath(tube.outline(1, shift: Offset(w * 0.12, w * 0.32)), shadow)
        ..drawPath(tube.outline(1), body)
        ..drawPath(tube.outline(0.68), top)
        ..drawPath(tube.outline(0.2, light: 0.4), gloss);
    }
  }

  @override
  bool shouldRepaint(SaucePainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.width != width ||
      !identical(old.lines, lines);
}

/// A line of liquid along a polyline (pixels): its poured part, with a
/// half width and a normal at every point.
class _Tube {
  _Tube(
    List<Offset> points, {
    required double width,
    required double progress,
    required double phase,
  }) {
    if (points.length < 2) return;
    final lengths = <double>[0];
    for (var i = 1; i < points.length; i++) {
      lengths.add(lengths.last + (points[i] - points[i - 1]).distance);
    }
    final total = lengths.last;
    final poured = total * progress;
    for (var i = 0; i < points.length; i++) {
      if (lengths[i] <= poured) {
        _centre.add(points[i]);
        _along.add(lengths[i]);
        continue;
      }
      final f = (poured - lengths[i - 1]) / (lengths[i] - lengths[i - 1]);
      _centre.add(Offset.lerp(points[i - 1], points[i], f)!);
      _along.add(poured);
      break;
    }
    if (_centre.length < 2) return;
    double smooth(double x) {
      final t = x.clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    for (var i = 0; i < _centre.length; i++) {
      final s = _along[i];
      final swell =
          1 +
          0.14 * sin(s / width * 0.55 + phase) +
          0.07 * sin(s / width * 1.7 + 2 * phase);
      // Both ends of the whole pour taper; the tip of a pour in progress
      // stays round.
      final taper = 0.4 + 0.6 * smooth(min(s, total - s) / (width * 3));
      _halves.add(width / 2 * swell * taper);
      final a = _centre[max(0, i - 1)];
      final b = _centre[min(_centre.length - 1, i + 1)];
      final d = b - a, l = d.distance;
      _normals.add(l == 0 ? const Offset(0, 1) : Offset(-d.dy / l, d.dx / l));
    }
  }

  final _centre = <Offset>[];
  final _along = <double>[];
  final _halves = <double>[];
  final _normals = <Offset>[];

  bool get isEmpty => _centre.length < 2;

  /// The outline at [scale] of the half width, moved by [shift], and pushed
  /// towards the light by [light] of the half width (for the gloss).
  Path outline(double scale, {Offset shift = Offset.zero, double light = 0}) {
    const toLight = Offset(-0.53, -0.85);
    final centres = <Offset>[];
    final left = <Offset>[], right = <Offset>[];
    for (var i = 0; i < _centre.length; i++) {
      final n = _normals[i];
      final facing = n.dx * toLight.dx + n.dy * toLight.dy;
      final c = _centre[i] + shift + n * (_halves[i] * light * facing);
      final h = _halves[i] * scale;
      centres.add(c);
      left.add(c + n * h);
      right.add(c - n * h);
    }
    // Round ends: half circles ahead of the last point (dir 1) and behind
    // the first (dir -1), from one side of the line to the other.
    Iterable<Offset> cap(int i, double dir) sync* {
      final n = _normals[i], t = Offset(n.dy, -n.dx);
      final h = _halves[i] * scale * dir;
      for (var k = 1; k < 6; k++) {
        final a = pi * k / 6;
        yield centres[i] + (n * cos(a) + t * sin(a)) * h;
      }
    }

    final pts = [
      ...left,
      ...cap(_centre.length - 1, 1),
      ...right.reversed,
      ...cap(0, -1),
    ];
    Offset mid(Offset a, Offset b) => (a + b) / 2;
    final start = mid(pts.last, pts.first);
    final path = Path()..moveTo(start.dx, start.dy);
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i], q = mid(p, pts[(i + 1) % pts.length]);
      path.quadraticBezierTo(p.dx, p.dy, q.dx, q.dy);
    }
    return path..close();
  }
}
