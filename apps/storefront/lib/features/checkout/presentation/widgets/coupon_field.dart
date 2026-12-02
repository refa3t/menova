import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pricing/pricing.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../offers/domain/cart_offer.dart';
import '../../../offers/presentation/offers_providers.dart';

/// The guest's coupon (P3-09): a code to apply, then what it gives this
/// cart or why it gives nothing.
class CouponField extends ConsumerStatefulWidget {
  const CouponField({
    super.key,
    required this.basis,
    required this.applied,
    required this.feePending,
  });

  final OfferBasis? basis;
  final AppliedOffer? applied;

  /// A delivery order whose fee is not priced yet (no location).
  final bool feePending;

  @override
  ConsumerState<CouponField> createState() => _CouponFieldState();
}

class _CouponFieldState extends ConsumerState<CouponField> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _apply() => ref.read(couponProvider.notifier).apply(_code.text);

  void _remove() {
    _code.clear();
    ref.read(couponProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(couponProvider);
    final coupon = couponOf(state);
    return coupon != null
        ? _applied(context, coupon)
        : _entry(checking: state is CouponChecking, state: state);
  }

  Widget _applied(BuildContext context, Offer coupon) {
    final basis = widget.basis;
    final miss = basis == null ? null : offerDiscount(coupon, basis).miss;
    final note = miss == OfferMiss.nothingToTake && widget.feePending
        // Free delivery waits for the fee, priced from the location.
        ? AppStrings.deliveryNeedsLocation
        : miss != null
        ? AppStrings.offerMiss(miss, coupon)
        : widget.applied?.offer.id == coupon.id
        ? AppStrings.couponApplied(coupon.code!)
        : AppStrings.betterOfferApplied;
    return Row(
      children: [
        Icon(
          Icons.local_offer_outlined,
          color: miss == null ? Theme.of(context).colorScheme.primary : null,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(note)),
        TextButton(onPressed: _remove, child: Text(AppStrings.removeCoupon)),
      ],
    );
  }

  Widget _entry({required bool checking, required CouponState state}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _code,
            textDirection: TextDirection.ltr,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _apply(),
            decoration: InputDecoration(
              labelText: AppStrings.couponLabel,
              errorText: switch (state) {
                CouponNotFound() => AppStrings.couponNotFound,
                CouponFailed() => AppStrings.couponOffline,
                _ => null,
              },
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: FilledButton.tonal(
            onPressed: checking ? null : _apply,
            child: Text(AppStrings.applyCoupon),
          ),
        ),
      ],
    );
  }
}
