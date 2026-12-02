import 'package:core/core.dart';

import 'issues.dart';

/// Validates an offer or coupon the admin edits (P3-09), as the Firestore
/// rules do (`validOffer`): a category must be one of [categoryIds].
List<DefinitionIssue> validateOffer(
  Offer o, {
  required Set<String> categoryIds,
}) {
  final log = IssueLog();
  final name = o.name.trim();
  if (name.length < 2 || name.length > 60) log.add('name', 'must be 2-60');
  log.requireNames(o.names);
  switch (o.kind) {
    case OfferKind.percent when o.value < 1 || o.value > 100:
      log.add('value', 'percent must be 1-100');
    case OfferKind.amount when o.value < 100:
      log.add('value', 'amount must be at least 1 EGP');
    case OfferKind.freeDelivery when o.value != 0:
      log.add('value', 'free delivery has no value');
    default:
  }
  if (o.categoryId case final c? when !categoryIds.contains(c)) {
    log.add('categoryId', 'unknown category "$c"');
  }
  if (o.minSubtotal < 0) log.add('minSubtotal', 'must be >= 0');
  if (o.maxDiscount case final m? when m < 100) {
    log.add('maxDiscount', 'must be at least 1 EGP');
  }
  if (o.startsAtMs case final s?) {
    if (o.endsAtMs case final e? when e <= s) {
      log.add('endsAtMs', 'must be after the start');
    }
  }
  if (o.maxUses case final m? when m < 1) log.add('maxUses', 'must be >= 1');
  if (o.code case final code?) {
    if (couponCode(code) != code) log.add('code', 'must be 3-20 of A-Z 0-9 -');
  } else if (o.maxUses != null) {
    log.add('maxUses', 'only a coupon counts uses');
  }
  return log.issues;
}
