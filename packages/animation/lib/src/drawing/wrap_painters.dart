part of '../anim_step.dart';

/// The rim: the crepe's thin cut edge, a little lighter than the walls
/// (their texture shows through), toasted darker on its outer side. [half]
/// draws only the far or the near half, so a heaped filling can sit
/// between them.
class _RimPainter extends CustomPainter {
  const _RimPainter(this.rim, this.lip, {this.half});

  final Rect rim;
  final double lip;
  final _RimHalf? half;

  @override
  void paint(Canvas canvas, Size size) {
    void ring(Rect r, Paint p) => switch (half) {
      null => canvas.drawOval(r, p),
      _RimHalf.back => canvas.drawArc(r, pi, pi, false, p),
      _RimHalf.front => canvas.drawArc(r, 0, pi, false, p),
    };
    ring(
      rim.inflate(lip / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lip
        ..color = const Color(0x40FFF1D6),
    );
    ring(
      rim.inflate(lip),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x598A5A2B),
    );
    // Where the inner wall goes down.
    ring(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x403A2410),
    );
  }

  @override
  bool shouldRepaint(_RimPainter oldDelegate) =>
      oldDelegate.rim != rim ||
      oldDelegate.lip != lip ||
      oldDelegate.half != half;
}

enum _RimHalf { back, front }

/// Stretches a radial gradient across its bounds, so its circle becomes
/// the ellipse the bounds hold (a wide mound, not a round spot).
class _StretchToBounds extends GradientTransform {
  const _StretchToBounds();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    if (bounds.isEmpty) return Matrix4.identity();
    final c = bounds.center;
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(bounds.width / bounds.height, 1, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}
