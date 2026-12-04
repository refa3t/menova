import 'package:product_builder/product_builder.dart';

import '../../../core/strings/app_strings.dart';
import '../../menu/domain/menu.dart';

/// What the guest has chosen on the open product, by name, for the "your
/// changes" line under the price (screens proposal a): the size, the real
/// choices, the extras and the removed defaults, the same parts the cart
/// shows. Generic: sizes, options and ingredients, never a category.
class BuilderChanges {
  const BuilderChanges({
    this.sizeName,
    this.optionNames = const [],
    this.extras = const [],
    this.removed = const [],
  });

  factory BuilderChanges.of(BuilderState state, Menu menu) {
    final def = state.definition;
    final s = state.selection;
    String name(String id) => switch (menu.ingredients[id]) {
      final i? => AppStrings.localized(i.name, i.names),
      null => id,
    };
    return BuilderChanges(
      sizeName: [
        for (final x in def.sizes)
          if (x.id == s.sizeId) AppStrings.localized(x.name, x.names),
      ].firstOrNull,
      optionNames: [
        for (final g in def.optionGroups)
          // Only real choices, not the default of a one-choice group.
          if (g.choices.length > 1)
            if (g.choices.where((c) => c.id == s.options[g.id]).firstOrNull
                case final choice?)
              AppStrings.localized(choice.name, choice.names),
      ],
      extras: [for (final e in state.extras.entries) (name(e.key), e.value)],
      removed: [for (final id in state.removed) name(id)],
    );
  }

  final String? sizeName;
  final List<String> optionNames;

  /// (name, quantity above the default) per added ingredient.
  final List<(String, int)> extras;

  /// Names of the defaults the guest removed ("No X").
  final List<String> removed;

  bool get isEmpty =>
      sizeName == null &&
      optionNames.isEmpty &&
      extras.isEmpty &&
      removed.isEmpty;
}
