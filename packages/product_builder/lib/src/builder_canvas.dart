import 'package:flutter/material.dart';

import 'canvas/canvas_layer.dart';
import 'canvas/canvas_layouts.dart';
import 'canvas/canvas_piece.dart';
import 'canvas/reduced_motion.dart';
import 'canvas/sauce_layer.dart';
import 'motion.dart';
import 'placement.dart';
import 'placement/placement_params.dart';

export 'canvas/canvas_layer.dart';

/// Draws a product: the base image with ingredient layers ordered by
/// `layerOrder`. Knows nothing about prices, carts or categories (ARC-06).
///
/// Units present on the first frame appear without animation. Each unit
/// added later enters as a new group with its ingredient's enter profile; a
/// removed unit leaves with the exit profile, last piece first. An
/// ingredient whose strategy is a [LinePlacement] (a sauce) is drawn as
/// liquid lines instead: poured in when added, faded out when removed.
///
/// Ingredients whose strategy is a [JointPlacement] are laid out together.
/// Their batch is the product's own units (every layer's
/// [CanvasLayer.defaultQty]), removed ones included: a removed default
/// keeps its spot, undrawn. Units beyond the defaults on the first frame
/// come after the batch, by ingredient then unit, whatever the order of the
/// layers; units shown later come after those, as they arrive, around the
/// pieces already there. So no piece moves while the product is open, and
/// the defaults get the same spots and every unit the same piece count
/// wherever the product is drawn (product page, cart line, edited line).
///
/// The canvas keeps what it has shown: a caller that shows another product
/// in its place (e.g. a list item reused for another product) must give it
/// a new key, so that it starts afresh. A new [placementParams] map (a
/// reloaded definition) or [density] lays everything out again.
class BuilderCanvas extends StatefulWidget {
  const BuilderCanvas({
    super.key,
    required this.baseImageUrl,
    required this.layers,
    required this.strategy,
    this.strategyByIngredient = const {},
    this.placementParams = const {},
    this.scale = 1,
    this.density = 1,
    this.surface = 1,
    this.piecesKey,
  });

  /// Key of the pieces' own repaint boundary (the base not included), so
  /// the orchestrator can capture them alone: a wrap shows its filling
  /// heaped from them. Same box as the canvas, before [scale] and
  /// [surface] (a capture of the boundary leaves both out).
  final GlobalKey? piecesKey;

  final String baseImageUrl;
  final List<CanvasLayer> layers;
  final PlacementStrategy strategy;

  /// Per-ingredient strategies that replace [strategy] (e.g. drizzled
  /// sauces over a band of fillings).
  final Map<String, PlacementStrategy> strategyByIngredient;
  final Map<String, num> placementParams;

  /// Visual size factor (e.g. per size option).
  final double scale;

  /// Piece count factor (larger sizes carry more pieces).
  final double density;

  /// How far the toppings reach on the current base (its `surface`): they
  /// are drawn that much smaller around the centre, e.g. inside a thicker
  /// rim, and move there smoothly when the base changes.
  final double surface;

  @override
  State<BuilderCanvas> createState() => _BuilderCanvasState();
}

class _BuilderCanvasState extends State<BuilderCanvas> {
  /// Highest unit count ever shown per ingredient, so removed units stay
  /// mounted long enough to animate out.
  final _shownUnits = <String, int>{};

  /// Units on the first frame: they appear without animation. Taken in
  /// [initState], even when that frame draws nothing.
  late final Map<String, int> _initialQty;

  final _layouts = CanvasLayouts();

  @override
  void initState() {
    super.initState();
    _initialQty = {for (final l in widget.layers) l.ingredientId: l.qty};
  }

  PlacementStrategy _strategyOf(String id) =>
      widget.strategyByIngredient[id] ?? widget.strategy;

  /// Whether [unit] of [ingredientId] came after the first frame, so it
  /// enters with an animation.
  bool _animatesIn(String ingredientId, int unit) =>
      unit >= (_initialQty[ingredientId] ?? 0);

  @override
  Widget build(BuildContext context) {
    for (final l in widget.layers) {
      final prev = _shownUnits[l.ingredientId] ?? 0;
      if (l.qty > prev) _shownUnits[l.ingredientId] = l.qty;
    }
    _layouts.update(
      layers: widget.layers,
      shownUnits: _shownUnits,
      strategyOf: _strategyOf,
      params: widget.placementParams,
      density: widget.density,
    );
    final layers = _byLayerOrder(widget.layers);

    // Isolates canvas repaints from the surrounding controls (P1-B06).
    return RepaintBoundary(
      child: AspectRatio(
        aspectRatio: 1,
        child: AnimatedScale(
          scale: widget.scale,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          child: LayoutBuilder(
            builder: (context, box) {
              final side = box.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: _base()),
                  // The pieces on a layer of their own (see piecesKey),
                  // within the base's surface.
                  Positioned.fill(
                    child: AnimatedScale(
                      scale: widget.surface,
                      duration: reducedMotionOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 280),
                      curve: Curves.easeOut,
                      child: RepaintBoundary(
                        key: widget.piecesKey,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final layer in layers) ..._layer(layer, side),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// By layer order; layers of one order keep the order they are given.
  static List<CanvasLayer> _byLayerOrder(List<CanvasLayer> layers) => [
    for (final (_, l)
        in [...layers.indexed]..sort((a, b) {
          final c = a.$2.layerOrder.compareTo(b.$2.layerOrder);
          return c != 0 ? c : a.$1.compareTo(b.$1);
        }))
      l,
  ];

  Widget _base() => RepaintBoundary(
    child: Image.network(
      widget.baseImageUrl,
      fit: BoxFit.contain,
      // Keep the previous base on screen while a new one (another option's
      // base) loads.
      gaplessPlayback: true,
      // Until the base arrives, toppings sit on a plain disc instead of
      // floating over the page.
      frameBuilder: (_, child, frame, sync) =>
          frame == null && !sync ? _plainDisc : child,
      // A missing base never breaks the screen; toppings still show on a
      // plain disc.
      errorBuilder: (_, _, _) => _plainDisc,
    ),
  );

  /// What [layer] draws on a canvas [side] wide: its sauce lines, or its
  /// pieces, for every unit shown so far.
  Iterable<Widget> _layer(CanvasLayer layer, double side) {
    final units = _shownUnits[layer.ingredientId] ?? 0;
    return switch (_strategyOf(layer.ingredientId)) {
      final LinePlacement s => _sauceUnits(layer, units, s),
      final s => _pieceUnits(layer, units, s, side),
    };
  }

  /// Every piece of the shown [units] of [layer], placed by [strategy].
  Iterable<Widget> _pieceUnits(
    CanvasLayer layer,
    int units,
    PlacementStrategy strategy,
    double side,
  ) sync* {
    final urls = layer.imageUrls;
    if (urls.isEmpty) return;
    final enter =
        enterProfiles[layer.enterProfile] ??
        enterProfiles[defaultEnterProfile]!;
    final exit =
        exitProfiles[layer.exitProfile] ?? exitProfiles[defaultExitProfile]!;
    final half = side / 2;
    // A larger size draws more pieces, not bigger ones.
    final size =
        side *
        (widget.placementParams.pieceSizeFor(layer.ingredientId) /
            pieceShrink(widget.density));
    for (var unit = 0; unit < units; unit++) {
      final pieces = _layouts.piecesOf(strategy, layer, unit);
      final seed = '${layer.ingredientId}#$unit';
      final enterDelays = staggerDelays(
        count: pieces.length,
        staggerMs: enter.staggerMs,
        jitterMs: enter.jitterMs,
        durMs: enter.durMs,
        capMs: enter.capMs,
        seed: seed,
      );
      final exitDelays = staggerDelays(
        count: pieces.length,
        staggerMs: exit.staggerMs,
        jitterMs: 0,
        durMs: exit.durMs,
        capMs: exit.capMs,
        seed: seed,
      );
      for (final (i, p) in pieces.indexed) {
        yield Positioned(
          key: ValueKey('$seed#$i'),
          left: half + p.dx * half - size / 2,
          top: half + p.dy * half - size / 2,
          width: size,
          height: size,
          child: CanvasPiece(
            // A joint unit keeps the variant count it was laid out with;
            // the images may have changed since (e.g. a reloaded menu with
            // fewer).
            url: urls[p.variant % urls.length],
            placement: p,
            diameter: side,
            enter: enter,
            exit: exit,
            enterDelay: enterDelays[i],
            // Last piece in, first piece out.
            exitDelay: exitDelays[pieces.length - 1 - i],
            seed: '$seed#$i',
            visible: unit < layer.qty,
            animateIn: _animatesIn(layer.ingredientId, unit),
          ),
        );
      }
    }
  }

  /// One liquid layer per unit of a sauce, over the whole canvas.
  Iterable<Widget> _sauceUnits(
    CanvasLayer layer,
    int units,
    LinePlacement strategy,
  ) sync* {
    final id = layer.ingredientId;
    final params = widget.placementParams;
    final color = Color((params.paramFor('color', id) ?? 0xFF7A3B1E).toInt());
    // Thinner at a larger size, like the pieces: it has more passes.
    final width =
        (params.paramFor('lineWidth', id) ?? 0.03).toDouble() /
        pieceShrink(widget.density);
    for (var unit = 0; unit < units; unit++) {
      final seed = '$id#$unit';
      yield Positioned.fill(
        key: ValueKey('$seed#sauce'),
        child: SauceLayer(
          lines: _layouts.linesOf(strategy, id, unit),
          color: color,
          width: width,
          seed: seed,
          visible: unit < layer.qty,
          animateIn: _animatesIn(id, unit),
        ),
      );
    }
  }
}

/// Stand-in for the base while it loads or when it fails.
const _plainDisc = DecoratedBox(
  decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFFE9C9A0)),
);
