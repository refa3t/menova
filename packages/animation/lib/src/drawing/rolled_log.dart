part of '../anim_step.dart';

/// A rolled product seen from above (a wrap): a cylinder lying across the
/// box at [rect] (fractions of the box), its outside the product's [back]
/// (round: lit along the top, in shade below), the sheet's edge as a seam
/// that turns with it ([turn], 0 to 1 over the roll), the left end closed
/// and the right end open on the rolled layers with the filling ([contents]
/// of [product]) inside: [open] (0 to 1) is how much of it is rolled in,
/// the filling there growing with it. An optional paper [sleeve] wraps its
/// left half. With [lite] (a phone), the same log without a blur or an
/// offscreen layer: soft shadows drawn as a few stacked shapes, fades folded
/// into the colours (see [AnimStepInput.lite]).
class RolledLog extends StatelessWidget {
  const RolledLog({
    super.key,
    required this.rect,
    required this.product,
    this.back,
    this.contents,
    this.sleeve,
    this.turn = 1,
    this.open = 1,
    this.sleeveOpacity = 1,
    this.lite = false,
  });

  final Rect rect;
  final Widget product;
  final Widget? back;
  final Rect? contents;
  final Color? sleeve;
  final double turn;
  final double open;

  /// How far the [sleeve] has come on (0 to 1), as it is put on.
  final double sleeveOpacity;

  /// Drawn for a phone's GPU (no blur, no layer).
  final bool lite;

  /// The tortilla's colour where no image shows (and under its outside).
  static const _sheet = Color(0xFFE9D3A2);

  /// The inside of the rolled layers at the open end.
  static const _inside = Color(0xFFF0DDB2);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final r = fractionRect(rect, size);
        if (!r.isFinite || r.width <= 0 || r.height <= 0) {
          return const SizedBox.shrink();
        }
        final h = r.height;
        // The ends, seen at a slant: narrow ovals as high as the log.
        final e = min(h * 0.36, r.width * 0.3);
        final leftEnd = Rect.fromCenter(
          center: Offset(r.left + e / 2, r.center.dy),
          width: e,
          height: h,
        );
        final rightEnd = Rect.fromCenter(
          center: Offset(r.right - e / 2, r.center.dy),
          width: e,
          height: h,
        );
        final body = Rect.fromLTRB(
          leftEnd.center.dx,
          r.top,
          rightEnd.center.dx,
          r.bottom,
        );
        final geometry = [size, rect];
        Path side(Size _) => Path.combine(
          PathOperation.union,
          Path()..addRect(body),
          Path()..addOval(leftEnd),
        );
        Path outline(Size s) => Path.combine(
          PathOperation.union,
          side(s),
          Path()..addOval(rightEnd),
        );

        // The outside turns as it rolls: its texture slides along it.
        final slack = max(0.0, r.width * 0.62 - h / 2);
        final shift = slack * (1 - 2 * turn.clamp(0.0, 1.0));
        final outside = ClipPath(
          clipper: _PathClip(side, geometry),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fromRect(
                rect: r,
                child: const ColoredBox(color: _sheet),
              ),
              if (back case final b?)
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center: r.center + Offset(0, shift),
                    width: r.width * 1.3,
                    height: r.width * 1.3,
                  ),
                  child: b,
                ),
              // Round: shade at the far and near sides, lit along the top.
              Positioned.fromRect(
                rect: r,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x80000000),
                        Color(0x14000000),
                        Color(0x30FFF3DC),
                        Color(0x00000000),
                        Color(0x40000000),
                        Color(0xA0000000),
                      ],
                      stops: [0, 0.16, 0.32, 0.5, 0.78, 1],
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: CustomPaint(
                  painter: _SeamPainter(body, turn.clamp(0.0, 1.0)),
                ),
              ),
            ],
          ),
        );

        // The open end: the rolled layers around the filling.
        final region = switch (contents) {
          final c? => fractionRect(c, size),
          null => null,
        };
        final show = open.clamp(0.0, 1.0);
        Widget? filling;
        // Lite: the filling fades in under the inside's colour (the same
        // look over that solid colour) instead of in a layer of its own.
        Widget? veil;
        if (region != null && !region.isEmpty && show > 0) {
          // As more of it is rolled in, the filling at the end grows from
          // a little in the middle to filling the layers.
          final k = h * 0.8 / region.height * (0.3 + 0.7 * show);
          final c = rightEnd.center;
          final fade = interval(show, 0, 0.25);
          final moved = Transform(
            transform: Matrix4.identity()
              ..translateByDouble(c.dx, c.dy, 0, 1)
              // Seen end-on, the filling is narrow (like the end itself).
              ..scaleByDouble(k * 0.55, k, 1, 1)
              ..translateByDouble(-region.center.dx, -region.center.dy, 0, 1),
            child: SizedBox.fromSize(size: size, child: product),
          );
          if (lite) {
            filling = moved;
            if (fade < 1) {
              veil = Positioned.fromRect(
                rect: rightEnd,
                child: ColoredBox(color: _inside.withValues(alpha: 1 - fade)),
              );
            }
          } else {
            filling = Opacity(opacity: fade, child: moved);
          }
        }
        final end = ClipPath(
          clipper: _PathClip((_) => Path()..addOval(rightEnd), geometry),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fromRect(
                rect: rightEnd,
                child: const ColoredBox(color: _inside),
              ),
              ?filling,
              ?veil,
              IgnorePointer(child: CustomPaint(painter: _EndPainter(rightEnd))),
            ],
          ),
        );

        final paperOn = sleeveOpacity.clamp(0.0, 1.0);
        final paper = paperOn > 0 ? sleeve : null;
        final cut = [
          Offset(r.left - e * 0.25, r.top - h * 0.1),
          Offset(r.left + r.width * 0.46, r.top - h * 0.1),
          Offset(r.left + r.width * 0.54, r.bottom + h * 0.1),
          Offset(r.left - e * 0.25, r.bottom + h * 0.1),
        ];

        // The paper: shaded along the log, lit across its middle.
        final paperColors = paper == null
            ? const <Color>[]
            : [
                Color.lerp(paper, const Color(0xFF000000), 0.25)!,
                Color.lerp(paper, const Color(0xFFFFFFFF), 0.3)!,
                paper,
                Color.lerp(paper, const Color(0xFF000000), 0.4)!,
              ];
        final paperStops = [
          for (final y in [
            r.top - h * 0.1,
            r.top + h * 0.3,
            r.top + h * 0.6,
            r.bottom + h * 0.1,
          ])
            (y / size.height).clamp(0.0, 1.0),
        ];
        Path shade(Size _) => Path()
          ..addPolygon([for (final p in cut) p + Offset(h * 0.06, 0)], true);

        return Stack(
          fit: StackFit.expand,
          children: [
            // Soft contact shadow under the log.
            // (A blurred shape, not a blurred layer: cheap every frame.)
            IgnorePointer(
              child: CustomPaint(
                painter: _SoftShape(
                  (s) => outline(s).shift(Offset(r.width * 0.01, h * 0.14)),
                  [...geometry, r.width, h],
                  const Color(0x66000000),
                  7,
                  lite: lite,
                ),
              ),
            ),
            outside,
            // The closed end: the sides folded in, a crease where they turn.
            IgnorePointer(
              child: CustomPaint(painter: _ClosedEndPainter(leftEnd, lite)),
            ),
            end,
            // Lite: the paper coming on in its colours, not in a layer.
            if (paper != null && lite) ...[
              IgnorePointer(
                child: CustomPaint(
                  painter: _SoftShape(
                    shade,
                    [...geometry, h],
                    const Color(0x59000000).withValues(alpha: 0.35 * paperOn),
                    3,
                    lite: true,
                    along: const Offset(1, 0),
                  ),
                ),
              ),
              IgnorePointer(
                child: CustomPaint(
                  painter: _PaperPainter(cut, [
                    for (final c in paperColors)
                      c.withValues(alpha: c.a * paperOn),
                  ], paperStops),
                ),
              ),
            ] else if (paper != null)
              Opacity(
                opacity: paperOn,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // The paper's shade on the log beside its slanted edge.
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _SoftShape(
                          shade,
                          [...geometry, h],
                          const Color(0x59000000),
                          3,
                        ),
                      ),
                    ),
                    ClipPath(
                      clipper: _PathClip(
                        (_) => Path()..addPolygon(cut, true),
                        geometry,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: paperColors,
                            stops: paperStops,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The sheet's outer edge along the log: it goes round as the log turns, so
/// it shows only while on the top side.
class _SeamPainter extends CustomPainter {
  const _SeamPainter(this.body, this.turn);

  final Rect body;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    // About one and a half turns over the roll.
    final angle = turn * 3 * pi + 0.6;
    final facing = sin(angle);
    if (facing <= 0) return;
    final y = body.center.dy - body.height / 2 * cos(angle) * 0.9;
    canvas.drawLine(
      Offset(body.left, y),
      Offset(body.right, y),
      Paint()
        ..color = Color.fromRGBO(70, 40, 16, 0.35 * facing)
        ..strokeWidth = max(1.0, body.height * 0.025),
    );
  }

  @override
  bool shouldRepaint(_SeamPainter oldDelegate) =>
      oldDelegate.body != body || oldDelegate.turn != turn;
}

/// The open end: the rolled layers as rings around the filling.
class _EndPainter extends CustomPainter {
  const _EndPainter(this.end);

  final Rect end;

  @override
  void paint(Canvas canvas, Size size) {
    final layer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, end.height * 0.05)
      ..color = const Color(0xFFE2C38C);
    for (final k in [0.04, 0.12]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: end.center,
          width: end.width * (1 - 2 * k),
          height: end.height * (1 - 2 * k),
        ),
        layer,
      );
    }
    canvas.drawOval(
      end.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x998A5A2B),
    );
  }

  @override
  bool shouldRepaint(_EndPainter oldDelegate) => oldDelegate.end != end;
}

/// The closed end: shade where the folded-in side turns under (lite: the
/// same line, unblurred and a little fainter).
class _ClosedEndPainter extends CustomPainter {
  const _ClosedEndPainter(this.end, [this.lite = false]);

  final Rect end;
  final bool lite;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, end.height * 0.03)
      ..color = lite ? const Color(0x443A2410) : const Color(0x553A2410);
    if (!lite) paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    canvas.drawArc(
      end.deflate(end.width * 0.18),
      pi * 0.6,
      pi * 0.8,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ClosedEndPainter oldDelegate) =>
      oldDelegate.end != end || oldDelegate.lite != lite;
}

/// A shape filled with [color] and blurred by [sigma] (a soft shadow), drawn
/// again only when [inputs] (all [build] reads besides the size) change.
/// With [lite], no blur: the shape stacked a few times, shifted along
/// [along] across about three sigma, so its edge that way fades in steps.
class _SoftShape extends CustomPainter {
  const _SoftShape(
    this.build,
    this.inputs,
    this.color,
    this.sigma, {
    this.lite = false,
    this.along = const Offset(0, 1),
  });

  final Path Function(Size size) build;
  final List<Object?> inputs;
  final Color color;
  final double sigma;
  final bool lite;
  final Offset along;

  static const _steps = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final path = build(size);
    if (!lite) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
      return;
    }
    // Each copy's share, so all of them overlapping make [color].
    final a = 1 - pow(1 - color.a, 1 / _steps).toDouble();
    final paint = Paint()..color = color.withValues(alpha: a);
    for (var i = 0; i < _steps; i++) {
      final k = (i / (_steps - 1) - 0.5) * 3 * sigma;
      canvas.drawPath(path.shift(along * k), paint);
    }
  }

  @override
  bool shouldRepaint(_SoftShape oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.sigma != sigma ||
      oldDelegate.lite != lite ||
      oldDelegate.along != along ||
      !listEquals(oldDelegate.inputs, inputs);
}

/// The paper (lite): the [cut] polygon filled with the vertical gradient
/// [colors] at [stops] of the box, no clip.
class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.cut, this.colors, this.stops);

  final List<Offset> cut;
  final List<Color> colors;
  final List<double> stops;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()..addPolygon(cut, true),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, size.height),
        colors,
        stops,
      ),
  );

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) =>
      !listEquals(oldDelegate.cut, cut) ||
      !listEquals(oldDelegate.colors, colors) ||
      !listEquals(oldDelegate.stops, stops);
}
