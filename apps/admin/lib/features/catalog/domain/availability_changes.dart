import 'package:core/core.dart';

import '../../audit/domain/audited_change.dart';

/// Longest single wait of an availability timer: browsers fire overlong
/// timers at once, so a far-off time is waited for in steps.
const maxRefreshDelay = Duration(hours: 12);

/// How long to wait at [now] before [next] (epoch milliseconds) comes:
/// never negative, at most [maxRefreshDelay].
Duration refreshDelay(DateTime now, int next) {
  final wait = Duration(milliseconds: next - now.millisecondsSinceEpoch);
  if (wait.isNegative) return Duration.zero;
  return wait > maxRefreshDelay ? maxRefreshDelay : wait;
}

/// [record] (a product or ingredient JSON) switched to [isAvailable], and
/// stopped until [until] (epoch milliseconds) when given. Any earlier
/// «until» is cleared: the writer replaces the whole document.
Json withAvailability(Json record, {required bool isAvailable, int? until}) =>
    {...record, 'isAvailable': isAvailable}
      ..remove('unavailableUntil')
      ..addAll({'unavailableUntil': ?until});

/// A kind of record the products and ingredients lists switch on and off.
/// A new listed kind is a new subclass; the list state, widgets and the
/// change rules below stay as they are.
abstract class ListedRecords<T> {
  const ListedRecords();

  /// Its collection: a record's document (and draft target) is
  /// `{collection}/{id}`.
  String get collection;

  /// The audit action of saving one.
  String get saveAction;

  String idOf(T record);
  bool isAvailable(T record);
  int? unavailableUntil(T record);
  Json toJson(T record);

  /// [json] in its stored form (a full save writes exactly this).
  Json normalized(Json json) => json;

  String pathOf(T record) => '$collection/${idOf(record)}';

  /// Whether [record] is available at [now] (a stop until a time counts).
  bool isAvailableAt(T record, DateTime now) => availableAt(
    isAvailable: isAvailable(record),
    unavailableUntil: unavailableUntil(record),
    now: now,
  );

  /// When [record] comes back by itself, if it is stopped until a time.
  DateTime? stoppedUntil(T record, DateTime now) => pendingUntil(
    isAvailable: isAvailable(record),
    unavailableUntil: unavailableUntil(record),
    now: now,
  );

  /// The audited saves that set [value] on [records] (start clears a stop
  /// until a time; stop is until switched on again), skipping those already
  /// there (the same write the single switch makes).
  List<AuditedChange> availabilityChanges(Iterable<T> records, bool value) =>
      _changes(records, isAvailable: value);

  /// The audited saves that stop [records] until [until] (epoch
  /// milliseconds, «إيقاف لنهاية اليوم»): they stay switched on and come
  /// back by themselves then.
  List<AuditedChange> stopUntilChanges(Iterable<T> records, int until) =>
      _changes(records, isAvailable: true, until: until);

  List<AuditedChange> _changes(
    Iterable<T> records, {
    required bool isAvailable,
    int? until,
  }) => [
    for (final r in records)
      ?_change(
        pathOf(r),
        toJson(r),
        normalized(
          withAvailability(toJson(r), isAvailable: isAvailable, until: until),
        ),
      ),
  ];

  /// The audited save of [before] to [after], or null when nothing changes.
  AuditedChange? _change(String path, Json before, Json after) =>
      before['isAvailable'] == after['isAvailable'] &&
          before['unavailableUntil'] == after['unavailableUntil']
      ? null
      : AuditedChange(
          action: saveAction,
          path: path,
          before: before,
          after: after,
        );
}

class ProductRecords extends ListedRecords<Product> {
  const ProductRecords();

  @override
  String get collection => 'products';
  @override
  String get saveAction => 'saveProduct';
  @override
  String idOf(Product record) => record.id;
  @override
  bool isAvailable(Product record) => record.isAvailable;
  @override
  int? unavailableUntil(Product record) => record.unavailableUntil;
  @override
  Json toJson(Product record) => record.toJson();
  @override
  Json normalized(Json json) => Product.fromJson(json).toJson();
}

class IngredientRecords extends ListedRecords<Ingredient> {
  const IngredientRecords();

  @override
  String get collection => 'ingredients';
  @override
  String get saveAction => 'saveIngredient';
  @override
  String idOf(Ingredient record) => record.id;
  @override
  bool isAvailable(Ingredient record) => record.isAvailable;
  @override
  int? unavailableUntil(Ingredient record) => record.unavailableUntil;
  @override
  Json toJson(Ingredient record) => record.toJson();
}

const productRecords = ProductRecords();
const ingredientRecords = IngredientRecords();

/// [ListedRecords.availabilityChanges] of products.
List<AuditedChange> productAvailabilityChanges(
  Iterable<Product> products,
  bool value,
) => productRecords.availabilityChanges(products, value);

/// [ListedRecords.stopUntilChanges] of products.
List<AuditedChange> productStopUntilChanges(
  Iterable<Product> products,
  int until,
) => productRecords.stopUntilChanges(products, until);

/// [ListedRecords.availabilityChanges] of ingredients.
List<AuditedChange> ingredientAvailabilityChanges(
  Iterable<Ingredient> ingredients,
  bool value,
) => ingredientRecords.availabilityChanges(ingredients, value);

/// [ListedRecords.stopUntilChanges] of ingredients.
List<AuditedChange> ingredientStopUntilChanges(
  Iterable<Ingredient> ingredients,
  int until,
) => ingredientRecords.stopUntilChanges(ingredients, until);

/// When a record stopped «لنهاية اليوم» at [now] comes back: the next
/// [dayEndHour]:00 in the device's local time (today if still ahead, else
/// tomorrow), as epoch milliseconds.
int dayEndUntil(DateTime now, int dayEndHour) =>
    nextDayEndAt(now.toLocal(), dayEndHour).millisecondsSinceEpoch;

/// The time a record is stopped until at [now], or null when it is not
/// stopped until a time (switched off records are stopped, with no time).
DateTime? pendingUntil({
  required bool isAvailable,
  required int? unavailableUntil,
  required DateTime now,
}) =>
    isAvailable &&
        unavailableUntil != null &&
        !availableAt(
          isAvailable: isAvailable,
          unavailableUntil: unavailableUntil,
          now: now,
        )
    ? DateTime.fromMillisecondsSinceEpoch(unavailableUntil)
    : null;
