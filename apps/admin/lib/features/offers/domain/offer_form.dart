import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';

import '../../../core/domain/names.dart';
import '../../../core/strings/app_strings.dart';
import 'offer_list.dart';

/// What the offer form holds, as typed (money in pounds).
class OfferFormInput {
  const OfferFormInput({
    required this.list,
    required this.nameAr,
    required this.nameEn,
    required this.kind,
    required this.value,
    required this.categoryId,
    required this.minOrder,
    required this.maxDiscount,
    required this.start,
    required this.lastDay,
    required this.isActive,
    required this.code,
    required this.maxUses,
  });

  final OfferList list;
  final String nameAr;
  final String nameEn;
  final OfferKind kind;
  final String value;
  final String? categoryId;
  final String minOrder;
  final String maxDiscount;
  final DateTime? start;

  /// The last day it runs (inclusive).
  final DateTime? lastDay;
  final bool isActive;
  final String code;
  final String maxUses;

  bool get isCoupon => list == OfferList.coupons;
}

/// The offer a form builds, or why it cannot be saved.
class OfferFormResult {
  const OfferFormResult({required this.offer, required this.issues});

  /// Null when there are [issues].
  final Offer? offer;
  final List<String> issues;
}

/// The value field of [o] as typed: a percent, an amount, or nothing.
String offerValueText(Offer o) => switch (o.kind) {
  OfferKind.percent => '${o.value}',
  OfferKind.amount => AppStrings.egp(o.value),
  OfferKind.freeDelivery => '',
};

/// An offer is stored with an exclusive end: the start of the day after
/// its last day.
int endsAtFor(DateTime lastDay) => DateTime(
  lastDay.year,
  lastDay.month,
  lastDay.day + 1,
).millisecondsSinceEpoch;

/// The last day an offer ending at [endsAtMs] runs.
DateTime lastDayOf(int endsAtMs) {
  final after = DateTime.fromMillisecondsSinceEpoch(endsAtMs);
  return DateTime(after.year, after.month, after.day - 1);
}

/// The offer [input] describes, checked like the Firestore rules (P3-09).
/// [original] is the offer edited (null for a new one); [existing] are the
/// offers of its list as they are now (a coupon's code must be free, and its
/// use count is kept as it is: orders change it while the form is open).
/// [newId] gives a new automatic offer its id.
OfferFormResult buildOffer({
  required OfferFormInput input,
  required Offer? original,
  required List<Offer> existing,
  required Set<String> categoryIds,
  required String Function() newId,
}) {
  final issues = <String>[];
  int? money(String text, String label) {
    if (text.trim().isEmpty) return null;
    final v = AppStrings.parseEgp(text);
    if (v == null) issues.add('$label: ${AppStrings.invalidMoney}');
    return v;
  }

  final coupon = input.isCoupon;
  final value = switch (input.kind) {
    OfferKind.percent => AppStrings.parseCount(input.value),
    OfferKind.amount => AppStrings.parseEgp(input.value),
    OfferKind.freeDelivery => 0,
  };
  if (value == null) issues.add(AppStrings.issue('value'));
  final minOrder = money(input.minOrder, AppStrings.minOrder) ?? 0;
  final maxDiscount = input.kind == OfferKind.amount
      ? null
      : money(input.maxDiscount, AppStrings.maxDiscountField);
  final usesText = input.maxUses.trim();
  final maxUses = usesText.isEmpty
      ? null
      : AppStrings.parseCount(input.maxUses);
  if (coupon && usesText.isNotEmpty && maxUses == null) {
    issues.add(AppStrings.issue('maxUses'));
  }
  final code = coupon ? (original?.code ?? couponCode(input.code)) : null;
  if (coupon && code == null) issues.add(AppStrings.issue('code'));
  if (coupon && original == null && existing.any((c) => c.id == code)) {
    issues.add(AppStrings.codeTaken);
  }
  final nameAr = input.nameAr.trim(), nameEn = input.nameEn.trim();
  final lastDay = input.lastDay;
  final offer = Offer(
    id: original?.id ?? code ?? newId(),
    name: nameAr,
    names: namesFrom(nameAr, nameEn),
    kind: input.kind,
    value: value ?? 0,
    categoryId: input.categoryId,
    minSubtotal: minOrder,
    maxDiscount: maxDiscount,
    startsAtMs: input.start?.millisecondsSinceEpoch,
    endsAtMs: lastDay == null ? null : endsAtFor(lastDay),
    isActive: input.isActive,
    code: code,
    maxUses: coupon ? maxUses : null,
    uses:
        existing.where((c) => c.id == original?.id).firstOrNull?.uses ??
        original?.uses ??
        0,
  );
  issues.addAll([
    for (final i in validateOffer(offer, categoryIds: categoryIds))
      AppStrings.issue(i.path),
  ]);
  final unique = issues.toSet().toList();
  return OfferFormResult(offer: unique.isEmpty ? offer : null, issues: unique);
}
