import '../motion.dart';

/// What the canvas draws for one ingredient.
class CanvasLayer {
  const CanvasLayer({
    required this.ingredientId,
    required this.imageUrls,
    required this.qty,
    required this.layerOrder,
    this.defaultQty = 0,
    this.enterProfile = defaultEnterProfile,
    this.exitProfile = defaultExitProfile,
  });

  final String ingredientId;

  /// Shape variants of the same piece. With none, no piece is drawn.
  final List<String> imageUrls;
  final int qty;

  /// Units the product comes with (its default quantity), shown or not:
  /// the batch of a joint layout (see `BuilderCanvas`).
  final int defaultQty;
  final int layerOrder;

  /// Registered motion profile keys (ANIMATIONS.md 2-4).
  final String enterProfile;
  final String exitProfile;
}
