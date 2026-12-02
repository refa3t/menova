part of '../anim_step.dart';

const _white = Color(0xFFFFFFFF);

/// A clear film stretched over a product (step param `cover`): a circle of
/// `area` (of half the box, at the largest size) tinted `color`
/// (`#RRGGBB`) at `opacity`, with highlights by `gloss` (0..1) and wrinkles
/// at its rim, pulled across from `from` (`left`, `right`, `top` or
/// `bottom`).
@immutable
class CoverSpec {
  const CoverSpec({
    this.area = 0.9,
    this.color = const Color(0xFFE8F2FA),
    this.opacity = 0.16,
    this.gloss = 0.7,
    this.side = 'left',
  });

  final double area;
  final Color color;
  final double opacity;
  final double gloss;
  final String side;

  static const _sides = {'left', 'right', 'top', 'bottom'};

  static CoverSpec? from(Object? raw) {
    if (raw is! Map) return null;
    final side = raw['from'];
    return CoverSpec(
      area: clampedParam(raw, 'area', 0.9, 0, 1),
      color: hexColor(raw['color']) ?? const Color(0xFFE8F2FA),
      opacity: clampedParam(raw, 'opacity', 0.16, 0, 1),
      gloss: clampedParam(raw, 'gloss', 0.7, 0, 1),
      side: side is String && _sides.contains(side) ? side : 'left',
    );
  }

  /// The unit vector the film is pulled along.
  Offset get direction => switch (side) {
    'right' => const Offset(-1, 0),
    'top' => const Offset(0, 1),
    'bottom' => const Offset(0, -1),
    _ => const Offset(1, 0),
  };

  @override
  bool operator ==(Object other) =>
      other is CoverSpec &&
      other.area == area &&
      other.color == color &&
      other.opacity == opacity &&
      other.gloss == gloss &&
      other.side == side;

  @override
  int get hashCode => Object.hash(area, color, opacity, gloss, side);
}

/// [child] with the film over it, pulled [progress] (0..1) of the way
/// across. Identity at 0.
class Covered extends StatelessWidget {
  const Covered({
    super.key,
    required this.progress,
    required this.spec,
    required this.child,
    this.baseScale = 1,
    this.lite = false,
  });

  final double progress;
  final CoverSpec spec;
  final Widget child;
  final double baseScale;

  /// For a phone's GPU: the film is cut to the pulled part by a rectangle
  /// (the pull is along an axis) instead of a path, its gloss kept inside
  /// it by drawing ovals. The same film, without an antialiased path clip
  /// every frame.
  final bool lite;

  @override
  Widget build(BuildContext context) {
    final p = progress.isFinite ? progress.clamp(0.0, 1.0) : 1.0;
    if (p == 0) return child;
    final area = (spec.area * (baseScale.isFinite ? baseScale : 1)).clamp(
      0.0,
      1.0,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(
          child: CustomPaint(
            painter: _FilmPainter(
              spec: spec,
              area: area,
              progress: p,
              lite: lite,
            ),
          ),
        ),
      ],
    );
  }
}

class _FilmPainter extends CustomPainter {
  _FilmPainter({
    required this.spec,
    required this.area,
    required this.progress,
    this.lite = false,
  });

  final CoverSpec spec;
  final double area;
  final double progress;
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 * area;
    if (r <= 0) return;
    final c = size.center(Offset.zero);
    final circle = Rect.fromCircle(center: c, radius: r);
    final d = spec.direction;
    // The pulled part: from the starting side up to the leading edge.
    final lead = c + d * (r * (2 * progress - 1));
    final normal = Offset(-d.dy, d.dx);
    final far = r * 2;
    final pulled = Path()
      ..moveTo((c - d * far + normal * far).dx, (c - d * far + normal * far).dy)
      ..lineTo((c - d * far - normal * far).dx, (c - d * far - normal * far).dy)
      ..lineTo((lead - normal * far).dx, (lead - normal * far).dy)
      ..lineTo((lead + normal * far).dx, (lead + normal * far).dy)
      ..close();
    canvas.save();
    if (lite) {
      // Everything below lies inside the film's oval but the gloss
      // streaks, drawn as ovals here: only the pulled side is cut off.
      final b = circle.inflate(r);
      canvas.clipRect(
        Rect.fromLTRB(
          d.dx < 0 ? lead.dx : b.left,
          d.dy < 0 ? lead.dy : b.top,
          d.dx > 0 ? lead.dx : b.right,
          d.dy > 0 ? lead.dy : b.bottom,
        ),
      );
    } else {
      canvas.clipPath(
        Path.combine(
          PathOperation.intersect,
          Path()..addOval(circle.inflate(r * 0.02)),
          pulled,
        ),
      );
    }
    canvas.drawOval(
      circle.inflate(r * 0.02),
      Paint()..color = spec.color.withValues(alpha: spec.opacity),
    );
    // Gloss: two soft diagonal streaks and a bright spot.
    final g = spec.gloss;
    for (final (x, w, a) in [(-0.35, 0.16, 0.5), (0.1, 0.08, 0.35)]) {
      final streak = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0x00FFFFFF),
            _white.withValues(alpha: a * g),
            const Color(0x00FFFFFF),
          ],
          stops: [
            (0.5 + x - w).clamp(0.0, 1.0),
            (0.5 + x).clamp(0.0, 1.0),
            (0.5 + x + w).clamp(0.0, 1.0),
          ],
        ).createShader(circle);
      if (lite) {
        canvas.drawOval(circle.inflate(r * 0.02), streak);
      } else {
        canvas.drawRect(circle, streak);
      }
    }
    canvas.drawCircle(
      c + Offset(-r * 0.45, -r * 0.45),
      r * 0.12,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                _white.withValues(alpha: 0.7 * g),
                const Color(0x00FFFFFF),
              ],
            ).createShader(
              Rect.fromCircle(
                center: c + Offset(-r * 0.45, -r * 0.45),
                radius: r * 0.12,
              ),
            ),
    );
    // Wrinkles where the film is pulled down over the rim.
    final wrinkle = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(r * 0.012, 0.5)
      ..color = _white.withValues(alpha: 0.45 * g);
    final rng = Random(5);
    for (var i = 0; i < 14; i++) {
      final a = rng.nextDouble() * 2 * pi;
      final len = r * (0.06 + 0.08 * rng.nextDouble());
      final at = c + Offset(cos(a), sin(a)) * r * 0.97;
      final inward = Offset(cos(a), sin(a)) * -len;
      final bend = Offset(-sin(a), cos(a)) * len * 0.25;
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(
            (at + inward / 2 + bend).dx,
            (at + inward / 2 + bend).dy,
            (at + inward).dx,
            (at + inward).dy,
          ),
        wrinkle,
      );
    }
    // The film's edge round the rim.
    canvas.drawOval(
      circle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(r * 0.025, 0.5)
        ..color = _white.withValues(alpha: 0.4 * g + 0.1),
    );
    canvas.restore();
    // The leading edge while it is being pulled.
    if (progress < 1) {
      final half = sqrt(max(r * r - pow((lead - c).distance, 2), 0)).toDouble();
      canvas.drawLine(
        lead + normal * half,
        lead - normal * half,
        Paint()
          ..strokeWidth = max(r * 0.03, 1)
          ..color = _white.withValues(alpha: 0.6),
      );
    }
  }

  @override
  bool shouldRepaint(_FilmPainter old) =>
      old.spec != spec ||
      old.area != area ||
      old.progress != progress ||
      old.lite != lite;
}
