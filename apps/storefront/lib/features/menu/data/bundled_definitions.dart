import 'package:animation/animation.dart';
import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:product_builder/product_builder.dart';

/// The category definitions bundled with the app, checked against what the
/// engines can actually draw and animate. Invalid ones are left out
/// (fail-closed), so their category never shows.
Map<String, CategoryDefinition> bundledDefinitions() => loadBundledDefinitions(
  placementStrategies: placementStrategies.keys.toSet(),
  animationSteps: animationStepKeys,
  enterProfiles: enterProfiles.keys.toSet(),
  exitProfiles: exitProfiles.keys.toSet(),
).definitions;
