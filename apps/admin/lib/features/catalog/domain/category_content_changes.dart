import 'package:core/core.dart';

import '../../audit/domain/audited_change.dart';

/// The categories the admin may show, hide and order (P3-05): only those
/// with a definition, in [all]'s order.
List<CategoryContent> definedCategories(
  List<CategoryContent> all,
  Set<String> definedIds,
) => [
  for (final c in all)
    if (definedIds.contains(c.categoryId)) c,
];

/// The audited save of a category's content from [before] to [after].
AuditedChange categoryContentChange(
  CategoryContent before,
  CategoryContent after,
) => AuditedChange(
  action: 'setCategoryVisibility',
  path: 'categoryContent/${after.categoryId}',
  before: before.toJson(),
  after: after.toJson(),
);

/// Showing or hiding [c] on the home page.
AuditedChange categoryVisibilityChange(CategoryContent c, bool isVisible) =>
    categoryContentChange(
      c,
      CategoryContent(
        categoryId: c.categoryId,
        isVisible: isVisible,
        displayOrder: c.displayOrder,
      ),
    );

/// Moving entry [i] of [list] to [j]: the two neighbours swap, numbered by
/// their new positions.
List<AuditedChange> categorySwapChanges(
  List<CategoryContent> list,
  int i,
  int j,
) {
  CategoryContent withOrder(CategoryContent c, int order) => CategoryContent(
    categoryId: c.categoryId,
    isVisible: c.isVisible,
    displayOrder: order,
  );
  return [
    categoryContentChange(list[i], withOrder(list[i], j)),
    categoryContentChange(list[j], withOrder(list[j], i)),
  ];
}
