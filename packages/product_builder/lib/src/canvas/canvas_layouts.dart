import 'dart:math';

import '../placement.dart';
import 'canvas_layer.dart';

/// Where a canvas's pieces and sauce lines go, computed once per unit (the
/// canvas rebuilds on every change of the selection) and kept while the
/// placement inputs stay the same. Internal to the canvas.
class CanvasLayouts {
  /// The inputs the layouts were made with: the placement params (by
  /// identity: a reloaded definition is a new map) and the density. When
  /// either changes, they are all made again, so none is kept for inputs
  /// that are gone.
  Map<String, num> _params = const {};
  double? _density;

  /// Sauce lines per unit.
  final _lines =
      <(String, int, LinePlacement), List<List<({double x, double y})>>>{};

  /// Pieces per unit of the ingredients placed on their own.
  final _pieces =
      <(String, int, PlacementStrategy, int), List<PiecePlacement>>{};

  /// Ingredients laid out together, per joint strategy; null until the
  /// first frame has set their batches.
  Map<JointPlacement, _JointLayout>? _joint;

  /// Brings the layouts up to date: drops them all when [params] or
  /// [density] changed, then lays out the joint units (see [_updateJoint]).
  void update({
    required List<CanvasLayer> layers,
    required Map<String, int> shownUnits,
    required PlacementStrategy Function(String ingredientId) strategyOf,
    required Map<String, num> params,
    required double density,
  }) {
    if (!identical(params, _params) || density != _density) {
      _params = params;
      _density = density;
      _lines.clear();
      _pieces.clear();
      // The same units again, in the same order: equal inputs give the
      // same spots, and a larger size more pieces.
      for (final g in _joint?.values ?? const <_JointLayout>[]) {
        g.pieces = const [];
      }
    }
    _updateJoint(layers, shownUnits, strategyOf);
  }

  /// Adds the joint units not laid out yet to their layouts and lays out
  /// what is new. On the first frame: the batch (every default unit, shown
  /// or not), then the units beyond it. Later: the units shown for the
  /// first time, after everything else. Units added together are taken by
  /// ingredient, then unit, so the result never depends on the layer order.
  void _updateJoint(
    List<CanvasLayer> layers,
    Map<String, int> shownUnits,
    PlacementStrategy Function(String ingredientId) strategyOf,
  ) {
    final first = _joint == null;
    final joint = _joint ??= {};
    final batch = <JointPlacement, List<PlacementUnit>>{};
    final added = <JointPlacement, List<PlacementUnit>>{};
    for (final l in layers) {
      if (strategyOf(l.ingredientId) case final JointPlacement s) {
        final g = joint.putIfAbsent(s, _JointLayout.new);
        final shown = shownUnits[l.ingredientId] ?? 0;
        final upTo = first ? max(shown, l.defaultQty) : shown;
        for (var u = 0; u < upTo; u++) {
          if (g.index.containsKey((l.ingredientId, u))) continue;
          final into = first && u < l.defaultQty ? batch : added;
          (into[s] ??= []).add(
            PlacementUnit(
              ingredientId: l.ingredientId,
              unit: u,
              variantCount: l.imageUrls.length,
            ),
          );
        }
      }
    }
    for (final MapEntry(key: s, value: g) in joint.entries) {
      if (first) g.together = g.addAll(batch[s]);
      g.addAll(added[s]);
      if (g.pieces.length == g.units.length) continue;
      g.pieces = s.placeAll(
        units: g.units,
        params: _params,
        together: g.together,
        density: _density!,
        placed: g.pieces,
      );
    }
  }

  /// The pieces of [unit] of [layer], placed by [strategy].
  List<PiecePlacement> piecesOf(
    PlacementStrategy strategy,
    CanvasLayer layer,
    int unit,
  ) {
    if (strategy is JointPlacement) {
      final g = _joint![strategy]!;
      return g.pieces[g.index[(layer.ingredientId, unit)]!];
    }
    final variants = layer.imageUrls.length;
    return _pieces.putIfAbsent(
      (layer.ingredientId, unit, strategy, variants),
      () => strategy.place(
        ingredientId: layer.ingredientId,
        unit: unit,
        variantCount: variants,
        params: _params,
        density: _density!,
      ),
    );
  }

  /// The sauce lines of [unit] of [ingredientId], poured by [strategy].
  List<List<({double x, double y})>> linesOf(
    LinePlacement strategy,
    String ingredientId,
    int unit,
  ) => _lines.putIfAbsent(
    (ingredientId, unit, strategy),
    () => strategy.lines(
      ingredientId: ingredientId,
      unit: unit,
      params: _params,
      density: _density!,
    ),
  );
}

/// The units a [JointPlacement] lays out on one canvas, the batch first,
/// and their pieces.
class _JointLayout {
  final units = <PlacementUnit>[];

  /// Position of (ingredient, unit) in [units].
  final index = <(String, int), int>{};

  /// How many of the first [units] are the batch (the product's defaults);
  /// set once, on the first frame.
  int together = 0;

  /// Pieces of a prefix of [units] (all of them once laid out).
  List<List<PiecePlacement>> pieces = const [];

  /// Appends [added] by ingredient, then unit; returns how many.
  int addAll(List<PlacementUnit>? added) {
    if (added == null) return 0;
    added.sort((a, b) {
      final c = a.ingredientId.compareTo(b.ingredientId);
      return c != 0 ? c : a.unit.compareTo(b.unit);
    });
    for (final u in added) {
      index[(u.ingredientId, u.unit)] = units.length;
      units.add(u);
    }
    return added.length;
  }
}
