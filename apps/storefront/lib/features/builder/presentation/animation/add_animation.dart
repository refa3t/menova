import 'dart:ui' as ui;

import 'package:animation/animation.dart';
import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:product_builder/product_builder.dart';

import '../../../menu/domain/menu.dart';
import '../../../menu/presentation/product_preview.dart';
import '../builder_assets.dart';
import 'product_capture.dart';

/// Plays the category's add-to-cart sequence over the screen, from the
/// builder's canvas to the cart icon. Display only: it never reads a price
/// or touches the cart, and a failure or cancellation changes nothing
/// (ARC-05). One per screen: it owns the running overlay and the captures
/// it shows, until it completes or the screen goes ([dispose]).
class AddAnimation {
  OverlayEntry? _entry;

  /// Raster of the canvas shown by the running animation, and of its
  /// pieces alone (a wrap heaps its filling from them).
  ui.Image? _snapshot;
  ui.Image? _pieces;

  /// Starts the sequence for the product as built in [state], drawn by the
  /// canvas at [canvasKey] (its pieces at [piecesKey]) and flying to
  /// [cartKey]. [onCompleted] runs when it ends. Returns false when nothing
  /// plays (no overlay, canvas or steps): the caller finishes at once.
  bool play(
    BuildContext context, {
    required BuilderState state,
    required Menu menu,
    required GlobalKey canvasKey,
    required GlobalKey piecesKey,
    required GlobalKey cartKey,
    required bool isPhone,
    required VoidCallback onCompleted,
  }) {
    final overlay = Overlay.maybeOf(context);
    final canvasBox =
        canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    if (overlay == null ||
        canvasBox == null ||
        overlayBox == null ||
        !canvasBox.hasSize) {
      return false;
    }
    Rect rectOf(RenderBox box) =>
        box.localToGlobal(Offset.zero, ancestor: overlayBox) & box.size;
    final cartBox = cartKey.currentContext?.findRenderObject() as RenderBox?;
    final def = state.definition;
    // This one setting only: a MediaQuery.of here would rebuild the whole
    // screen on every later change (e.g. the keyboard's insets).
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final sequence = StepSequence.fromDefinition(def);
    final total = sequenceDuration(
      sequence,
      const Duration(milliseconds: 2000),
    );
    ({List<PlannedStep> steps, Duration total}) planned({
      required bool reduceMotion,
    }) => planSequence(
      sequence: sequence,
      registry: animSteps,
      total: total,
      reduceMotion: reduceMotion,
    );
    var plan = planned(reduceMotion: reduceMotion);
    // Nothing to play: nothing to capture.
    if (plan.steps.isEmpty) return false;

    double pixelRatio() => MediaQuery.devicePixelRatioOf(context);
    // The customer's product exactly as built, frozen at the press: one
    // raster of the canvas, so the per-frame cooking filter recolours a
    // single image instead of every piece (P1-B06).
    final raster = captureBoundary(
      canvasBox,
      devicePixelRatio: pixelRatio(),
      lite: isPhone,
    );
    _replaceSnapshot(raster);
    // Without it (not capturable here) the selection is drawn again every
    // frame: only the short version, never the full sequence over it.
    if (raster == null && !reduceMotion) {
      plan = planned(reduceMotion: true);
      if (plan.steps.isEmpty) return false;
    }
    // Its pieces alone, only for a step that shows them apart from the
    // product: a wrap's open end (its `opening`), or any step that asks for
    // them (`pieces`, e.g. to sink them into melting cheese). A pizza needs
    // none.
    final pieces = raster != null && plan.steps.any(_showsContents)
        ? captureBoundary(
            piecesKey.currentContext?.findRenderObject(),
            devicePixelRatio: pixelRatio(),
            lite: isPhone,
          )
        : null;
    _replacePieces(pieces);
    final Widget product = raster != null
        ? RawImage(image: raster, fit: BoxFit.contain)
        : ProductPreview(
            menu: menu,
            definition: def,
            product: state.product,
            selection: state.selection,
          );
    final images = animationImages(def, menu);

    final entry = OverlayEntry(
      builder: (_) => StepRunner(
        steps: plan.steps,
        total: plan.total,
        input: AnimStepInput(
          product: product,
          productRect: rectOf(canvasBox),
          cartTarget: cartBox == null ? null : rectOf(cartBox).center,
          images: images,
          reduceMotion: reduceMotion || raster == null,
          lite: isPhone,
          baseScale: state.sizeScale,
          // Captured inside the canvas's size and surface scales, which the
          // capture leaves out (the full raster has them): scaled again.
          contents: pieces == null
              ? null
              : Transform.scale(
                  scale: state.sizeScale * state.activeBase.surface,
                  child: RawImage(image: pieces, fit: BoxFit.contain),
                ),
        ),
        onEvent: (e) {
          if (e == AnimEvent.completed) {
            dispose();
            onCompleted();
          }
        },
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    return true;
  }

  /// Removes the running animation, if any, and frees its captures. The
  /// cart item is already committed (ARC-07).
  void dispose() {
    _entry?.remove();
    _entry = null;
    _replaceSnapshot(null);
    _replacePieces(null);
  }

  void _replaceSnapshot(ui.Image? image) {
    _snapshot?.dispose();
    _snapshot = image;
  }

  void _replacePieces(ui.Image? image) {
    _pieces?.dispose();
    _pieces = image;
  }

  /// Whether [step] shows the product's pieces apart from it: the engine
  /// reads them (`AnimStepInput.contents`) for a wrap's open end, or when
  /// the step asks for them (param `pieces`).
  static bool _showsContents(PlannedStep step) =>
      WrapOpening.from(step.params['opening']) != null ||
      step.params['pieces'] == true;
}
