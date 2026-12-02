import 'dart:math';

import 'package:flutter/material.dart';

import '../motion.dart';
import '../placement.dart';
import 'reduced_motion.dart';

/// One piece of an ingredient: its image at its placement, entering with
/// [enter] and leaving with [exit] (ANIMATIONS.md 2-4).
class CanvasPiece extends StatefulWidget {
  const CanvasPiece({
    super.key,
    required this.url,
    required this.placement,
    required this.diameter,
    required this.enter,
    required this.exit,
    required this.enterDelay,
    required this.exitDelay,
    required this.seed,
    required this.visible,
    required this.animateIn,
  });

  final String url;
  final PiecePlacement placement;
  final double diameter;
  final EnterProfile enter;
  final ExitProfile exit;
  final Duration enterDelay;
  final Duration exitDelay;
  final String seed;
  final bool visible;
  final bool animateIn;

  @override
  State<CanvasPiece> createState() => _CanvasPieceState();
}

class _CanvasPieceState extends State<CanvasPiece>
    with TickerProviderStateMixin {
  late final AnimationController _in;
  late final AnimationController _out;
  late final double _spin; // -1..1
  late final double _spread; // -1..1
  int _generation = 0;

  bool get _reduceMotion => reducedMotionOf(context);

  @override
  void initState() {
    super.initState();
    final rnd = StableRandom(stableSeed(widget.seed));
    _spin = rnd.nextDouble() * 2 - 1;
    _spread = rnd.nextDouble() * 2 - 1;
    _in = AnimationController(vsync: this, value: widget.animateIn ? 0 : 1);
    _out = AnimationController(vsync: this, value: widget.visible ? 0 : 1);
    if (widget.animateIn && widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _playIn());
    }
  }

  @override
  void didUpdateWidget(CanvasPiece old) {
    super.didUpdateWidget(old);
    if (old.visible && !widget.visible) _playOut();
    if (!old.visible && widget.visible) {
      _out.value = 0;
      _in.value = 0;
      _playIn();
    }
  }

  Future<void> _playIn() async {
    if (!mounted) return;
    final gen = ++_generation;
    final reduce = _reduceMotion;
    if (!reduce && widget.enterDelay > Duration.zero) {
      await Future<void>.delayed(widget.enterDelay);
    }
    if (!mounted || gen != _generation) return;
    _in.duration = Duration(milliseconds: reduce ? 120 : widget.enter.durMs);
    _in.forward(from: 0);
  }

  Future<void> _playOut() async {
    final gen = ++_generation;
    final reduce = _reduceMotion;
    if (!reduce && widget.exitDelay > Duration.zero) {
      await Future<void>.delayed(widget.exitDelay);
    }
    if (!mounted || gen != _generation) return;
    _out.duration = Duration(milliseconds: reduce ? 100 : widget.exit.durMs);
    _out.forward(from: 0);
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = Image.network(
      widget.url,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    return AnimatedBuilder(
      animation: Listenable.merge([_in, _out]),
      child: image,
      builder: (context, child) {
        final pose = _pose(_reduceMotion);
        if (pose.opacity <= 0) return const SizedBox.shrink();
        return Opacity(
          opacity: pose.opacity.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: pose.offset,
            child: Transform.rotate(
              angle: pose.angle,
              child: Transform.scale(scale: pose.scale, child: child),
            ),
          ),
        );
      },
    );
  }

  /// Where the piece is drawn now, entering and leaving included.
  ({double opacity, double scale, double angle, Offset offset}) _pose(
    bool reduce,
  ) {
    final p = widget.placement;
    final d = widget.diameter;
    var opacity = 1.0, scale = p.scale, angle = p.rotation;
    var dx = 0.0, dy = 0.0;

    // Enter.
    final ti = _in.value;
    if (ti < 1) {
      final e = widget.enter;
      if (reduce) {
        opacity = ti;
      } else {
        final c = e.curve.transform(ti);
        final rest = 1 - c;
        opacity = (ti / e.fadePortion).clamp(0.0, 1.0);
        scale = p.scale * (e.fromScale + (1 - e.fromScale) * c);
        angle = p.rotation + _spin * e.spinDeg * pi / 180 * rest;
        dy = e.fromYPct / 100 * d * rest;
        dx = _spread * e.spreadPct / 100 * d * rest;
        if (e.arcPct > 0) dy -= sin(pi * ti) * e.arcPct / 100 * d;
        if (e.swayPct > 0) {
          dx += sin(ti * 2 * pi) * e.swayPct / 100 * d * rest;
        }
      }
    }

    // Exit.
    final to = _out.value;
    if (to > 0) {
      final x = widget.exit;
      final c = x.curve.transform(to);
      opacity *= 1 - to;
      if (!reduce) {
        scale *= 1 + (x.toScale - 1) * c;
        dy += x.liftPct / 100 * d * c;
        angle += x.spinDeg * pi / 180 * c;
      }
    }
    return (
      opacity: opacity,
      scale: scale,
      angle: angle,
      offset: Offset(dx, dy),
    );
  }
}
