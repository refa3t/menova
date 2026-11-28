import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart'
    show FieldValue, FirebaseException, FirebaseFirestore;
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import '../domain/order_gateway.dart';

/// Writes the order once, inside a transaction keyed by its requestId:
/// an existing order with the same payloadHash is returned, a different one
/// is a conflict, otherwise it is created. Transactions never run offline
/// and are not queued, so nothing is sent automatically after the app is
/// closed (CLAUDE.md 5.2).
class FirestoreOrderGateway implements OrderGateway {
  const FirestoreOrderGateway(
    this._db, {
    this.timeout = const Duration(seconds: 15),
  });

  final FirebaseFirestore _db;
  final Duration timeout;

  @override
  Future<String?> find(String requestId) async {
    final snap = await _db
        .collection('orders')
        .doc(requestId)
        .get()
        .timeout(timeout);
    return snap.exists ? (snap.data()?['payloadHash'] as String?) : null;
  }

  @override
  Future<SubmitResult> submit(Order order) async {
    final ref = _db.collection('orders').doc(order.requestId);
    try {
      return await _db
          .runTransaction<SubmitResult>((tx) async {
            final existing = await tx.get(ref);
            // A coupon order counts one use in the same write (P3-09).
            final code = order.offer?.code;
            final couponRef = code == null
                ? null
                : _db.collection('coupons').doc(code);
            final coupon = couponRef == null ? null : await tx.get(couponRef);
            final decision = decideExisting(
              existingHash: existing.exists
                  ? (existing.data()?['payloadHash'] as String?)
                  : null,
              order: order,
            );
            if (decision case Submitted(alreadyExisted: false)) {
              if (couponRef != null) {
                final data = coupon?.data();
                final uses = data?['uses'] as int? ?? 0;
                final max = data?['maxUses'] as int?;
                if (data == null || (max != null && uses >= max)) {
                  return const OfferUnavailable();
                }
                tx.update(couponRef, {
                  'uses': uses + 1,
                  'lastOrderId': order.requestId,
                });
              }
              tx.set(ref, {
                ...order.toJson(),
                'serverCreatedAt': FieldValue.serverTimestamp(),
              });
            }
            return decision;
          })
          .timeout(timeout);
    } on TimeoutException {
      debugPrint('checkout: submit timed out');
      return const NotConfirmed();
    } on FirebaseException catch (e) {
      debugPrint('checkout: submit failed: ${e.code} ${e.message}');
      // permission-denied here means the id exists but belongs to someone
      // else or the payload broke the rules: a conflict, unless the order
      // has an offer the server no longer accepts (ended by its clock,
      // changed, used up), which the guest can drop and send again.
      if (e.code != 'permission-denied') return const NotConfirmed();
      return order.offer == null ? const Conflict() : const OfferUnavailable();
    }
  }
}
