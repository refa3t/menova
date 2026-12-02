import 'package:flutter/material.dart';

import 'reduced_motion.dart';
import 'sauce_painter.dart';

/// One unit of a sauce: its lines drawn as a liquid. Poured along its
/// length when added, faded out when removed; a default unit is simply there.
class SauceLayer extends StatefulWidget {
  const SauceLayer({
    super.key,
    required this.lines,
    required this.color,
    required this.width,
    required this.seed,
    required this.visible,
    required this.animateIn,
  });

  /// Polylines in normalized base coordinates (see [LinePlacement]).
  final List<List<({double x, double y})>> lines;
  final Color color;

  /// Line width as a fraction of the base radius.
  final double width;
  final String seed;
  final bool visible;
  final bool animateIn;

  @override
  State<SauceLayer> createState() => _SauceLayerState();
}

class _SauceLayerState extends State<SauceLayer> with TickerProviderStateMixin {
  late final AnimationController _pour;
  late final AnimationController _out;

  bool get _reduceMotion => reducedMotionOf(context);

  @override
  void initState() {
    super.initState();
    _pour = AnimationController(vsync: this, value: widget.animateIn ? 0 : 1);
    _out = AnimationController(vsync: this, value: widget.visible ? 0 : 1);
    if (widget.animateIn && widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _playIn());
    }
  }

  @override
  void didUpdateWidget(SauceLayer old) {
    super.didUpdateWidget(old);
    if (old.visible && !widget.visible) _playOut();
    if (!old.visible && widget.visible) {
      _out.value = 0;
      _pour.value = 0;
      _playIn();
    }
  }

  void _playIn() {
    if (!mounted) return;
    // With reduced motion the sauce fades in whole instead of pouring.
    _pour.duration = Duration(milliseconds: _reduceMotion ? 120 : 900);
    _pour.forward(from: 0);
  }

  void _playOut() {
    _out.duration = Duration(milliseconds: _reduceMotion ? 100 : 320);
    _out.forward(from: 0);
  }

  @override
  void dispose() {
    _pour.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_pour, _out]),
        builder: (context, _) {
          final reduce = _reduceMotion;
          final t = _pour.value;
          final progress = reduce ? 1.0 : Curves.easeInOut.transform(t);
          final opacity = (reduce ? t : 1.0) * (1 - _out.value);
          if (opacity <= 0 || progress <= 0) return const SizedBox.shrink();
          final paint = CustomPaint(
            painter: SaucePainter(
              lines: widget.lines,
              color: widget.color,
              width: widget.width,
              progress: progress,
              seed: widget.seed,
            ),
          );
          return opacity < 1 ? Opacity(opacity: opacity, child: paint) : paint;
        },
      ),
    );
  }
}
