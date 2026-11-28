import 'package:core/core.dart';

import 'band_placement.dart';
import 'drizzle_placement.dart';
import 'even_placement.dart';
import 'placement_strategy.dart';
import 'rings_placement.dart';
import 'sauce_placement.dart';
import 'scatter_placement.dart';

/// Registered placement strategies, resolved by the key in the definition.
/// A new strategy is a new class registered here (ARC-08).
const placementStrategies = <String, PlacementStrategy>{
  'scatter': ScatterPlacement(),
  'rings': RingsPlacement(),
  'band': BandPlacement(),
  'drizzle': DrizzlePlacement(),
  'sauce': SaucePlacement(),
  'even': EvenPlacement(),
};

/// The registered strategies a definition assigns to single ingredients
/// (`placement.byIngredient`); unknown keys are left out (the validator
/// rejects them first).
Map<String, PlacementStrategy> strategiesByIngredient(PlacementSpec spec) => {
  for (final e in spec.byIngredient.entries)
    e.key: ?placementStrategies[e.value],
};
