import 'package:core/core.dart';

import '../../../core/strings/app_strings.dart';

/// Labels for an item's frozen details, shared by the board card and the
/// kitchen ticket so both read the same.
extension OrderItemLabels on OrderItem {
  /// "2 × Margherita".
  String get title => '$qty × $productName';

  /// Size and options, "Large · Thin"; empty when there are none.
  String get choices => [sizeName, ...optionNames.values].nonNulls.join(' · ');

  String ingredientName(String id) => ingredientNames[id] ?? id;

  /// "+ Cheese", or "+ Cheese ×2" for more than one extra.
  String extraLabel(String id, int qty) =>
      qty > 1 ? '+ ${ingredientName(id)} ×$qty' : '+ ${ingredientName(id)}';

  /// "بدون X" for a removed default.
  String withoutLabel(String id) => '${AppStrings.without} ${ingredientName(id)}';

  /// The guest's note on this item; null when there is none.
  String? get notesLabel => selection.notes.isEmpty
      ? null
      : '${AppStrings.notes}: ${selection.notes}';
}

/// Labels for an order's frozen details.
extension OrderLabels on Order {
  /// The guest's note on the whole order; null when there is none.
  String? get notesLabel =>
      notes.isEmpty ? null : '${AppStrings.orderNotes}: $notes';

  /// The discount line's label; null without an offer.
  String? get discountLabel => switch (offer) {
    final o? => AppStrings.discountOf(o.code ?? o.name),
    null => null,
  };
}
