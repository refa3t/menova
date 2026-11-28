part of '../anim_step.dart';

/// A clip computed by [build], again only when [inputs] (all [build] reads
/// besides the size) change: a rebuild with the same inputs keeps the clip
/// and its painting.
class _PathClip extends CustomClipper<Path> {
  const _PathClip(this.build, this.inputs);

  final Path Function(Size size) build;
  final List<Object?> inputs;

  @override
  Path getClip(Size size) => build(size);

  @override
  bool shouldReclip(_PathClip oldClipper) =>
      !listEquals(oldClipper.inputs, inputs);
}

/// A cheap stand-in for a blur of [sigma] (no blur pass, for a phone's
/// GPU): [child] drawn five times, faint and spread around, so its edge
/// fades out. Meant to be drawn once, inside a [Still].
Widget spreadShadow(double sigma, Widget child) {
  final r = sigma * 0.7;
  return Stack(
    fit: StackFit.expand,
    children: [
      for (final o in const [
        Offset.zero,
        Offset(-1, -1),
        Offset(1, -1),
        Offset(-1, 1),
        Offset(1, 1),
      ])
        Transform.translate(
          offset: o * r,
          child: Opacity(opacity: 0.3, child: child),
        ),
    ],
  );
}
