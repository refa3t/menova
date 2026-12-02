part of '../anim_step.dart';

/// The product looking baked by [amount] in [0, 1]: more saturated, warmer
/// and a little darker, with the crust browning from the edge inward and a
/// soft bubbling shimmer while cooking. Identity at 0.
class Cooked extends StatelessWidget {
  const Cooked({
    super.key,
    required this.amount,
    required this.child,
    this.saturation = 1.45,
    this.bubble = 0,
    this.lite = false,
  });

  final double amount;
  final Widget child;

  /// Drawn for a phone ([AnimStepInput.lite]): the fully baked look is
  /// painted once into an image (a [Still], shared by every [Cooked] of the
  /// same [child]) and faded in over the product by [amount], so a frame
  /// draws two images and no layers; no bubbling.
  final bool lite;

  /// Saturation reached when fully baked.
  final double saturation;

  /// Bubbling phase in [0, 1) (0 = still).
  final double bubble;

  @override
  Widget build(BuildContext context) {
    final a = amount.clamp(0.0, 1.0);
    if (a == 0) return child;
    if (lite) {
      final baked = Still(
        share: child,
        inputs: ['cooked', saturation],
        opacity: a,
        child: Kept(
          inputs: ['cooked', saturation, child],
          child: Cooked(amount: 1, saturation: saturation, child: child),
        ),
      );
      return a == 1
          ? baked
          : Stack(
              // The product laid out as on its own.
              fit: StackFit.passthrough,
              children: [
                child,
                Positioned.fill(child: baked),
              ],
            );
    }
    // Both tints are drawn atop the product's own pixels only (srcATop), so
    // a product that does not fill its box (a half-moon crepe) gets no ring
    // in the empty space around it.
    Widget tinted = ShaderMask(
      blendMode: BlendMode.srcATop,
      // Fully baked (the usual case) shares one callback, so a rebuild does
      // not repaint it.
      shaderCallback: a == 1 ? _fullyBaked : (bounds) => _crust(a, bounds),
      child: ColorFiltered(
        colorFilter: cookedFilter(a, saturation),
        child: child,
      ),
    );
    if (bubble > 0) {
      // Bubbling: a faint warm shimmer drifting over the top.
      tinted = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => RadialGradient(
          center: Alignment(0.35 * _wave(bubble), 0.35 * _wave(bubble + 0.25)),
          radius: 0.55,
          colors: [
            const Color(0xFFFFE0A0).withValues(alpha: 0.18 * a),
            const Color(0x00FFE0A0),
          ],
        ).createShader(bounds),
        child: tinted,
      );
    }
    return tinted;
  }

  static Shader _fullyBaked(Rect bounds) => _crust(1, bounds);

  /// Crust browning: a warm brown ring that creeps inward.
  static Shader _crust(double a, Rect bounds) => RadialGradient(
    colors: [
      const Color(0x00000000),
      const Color(0x00000000),
      const Color(0xFF6B3410).withValues(alpha: 0.45 * a),
      const Color(0x00000000),
    ],
    stops: [0, 0.80 - 0.06 * a, 0.92, 1],
  ).createShader(bounds);

  static double _wave(double x) => (x * 2 % 2 - 1).abs() * 2 - 1;
}

/// Saturation boost, warm shift (R up, B down) and slight darkening, lerped
/// from identity by [a]. Matrix form keeps transparent edges untouched.
ColorFilter cookedFilter(double a, double saturation) {
  final s = 1 + (saturation - 1) * a;
  // Luminance weights (Rec. 709).
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
  final warmR = 1 + 0.08 * a, warmB = 1 - 0.14 * a, dark = 1 - 0.10 * a;
  return ColorFilter.matrix([
    (sr + s) * warmR * dark, sg * warmR * dark, sb * warmR * dark, 0, 0, //
    sr * dark, (sg + s) * dark, sb * dark, 0, 0, //
    sr * warmB * dark, sg * warmB * dark, (sb + s) * warmB * dark, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);
}

/// [product] without the [Cooked] around it, if any: what an image of it is
/// shared by, and what a shadow is drawn from ([Cooked] only recolours, its
/// alpha is the product's).
Widget _uncooked(Widget product) => product is Cooked ? product.child : product;
