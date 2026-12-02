import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/time/clock.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../delivery/domain/delivery_quote.dart';
import '../../delivery/presentation/delivery_controller.dart';
import '../../delivery/presentation/delivery_location.dart';
import '../../menu/presentation/menu_providers.dart';
import '../../offers/domain/cart_offer.dart';
import '../../offers/presentation/offers_providers.dart';
import '../domain/checkout_summary.dart';
import '../domain/guest_form.dart';
import '../domain/price_diff.dart';
import 'checkout_controller.dart';
import 'checkout_providers.dart';
import 'checkout_state.dart';
import 'widgets/coupon_field.dart';
import 'widgets/price_changes_dialog.dart';
import 'widgets/total_row.dart';

/// Guest checkout (P1-E04). The guest's details are kept on their device.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  Fulfillment _fulfillment = Fulfillment.pickup;

  /// The offer and discount on screen, checked again when confirming.
  AppliedOffer? _shownOffer;

  @override
  void initState() {
    super.initState();
    ref.read(analyticsProvider).event('begin_checkout', {
      'items': ref.read(cartProvider).lines.length,
    });
    final saved = ref.read(guestStorageProvider).load();
    if (saved == null) return;
    _name.text = saved.name;
    _phone.text = saved.phone;
    _address.text = saved.address ?? '';
    _fulfillment = saved.fulfillment;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The guest as kept for next time: no location, which is asked again.
  void _saveGuest() => ref.read(guestStorageProvider).save(_customer(null));

  GuestCustomer _customer(DeliveryQuote? quote) => GuestCustomer(
    name: _name.text.trim(),
    phone: GuestValidation.normalizePhone(_phone.text),
    fulfillment: _fulfillment,
    address: _fulfillment == Fulfillment.delivery ? _address.text.trim() : null,
    location: quote?.location,
    distanceMeters: quote?.distanceMeters,
  );

  /// The priced delivery, when one is priced.
  DeliveryQuote? _quote() => switch (ref.read(deliveryProvider)) {
    DeliveryQuoted(:final quote) => quote,
    _ => null,
  };

  void _confirm() {
    if (!_form.currentState!.validate()) return;
    final quote = _fulfillment == Fulfillment.delivery ? _quote() : null;
    if (_fulfillment == Fulfillment.delivery && quote == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppStrings.deliveryNeedsLocation)),
        );
      return;
    }
    _saveGuest();
    ref
        .read(checkoutProvider.notifier)
        .confirm(
          customer: _customer(quote),
          notes: _notes.text.trim(),
          shownDeliveryFee: quote?.fee ?? 0,
          shownOffer: _shownOffer,
        );
  }

  void _onState(CheckoutState? _, CheckoutState next) {
    switch (next) {
      case CheckoutDone(:final orderId):
        context.go('/order/$orderId');
      case CheckoutPriceChanged(:final diffs):
        _showDiffs(diffs);
      case CheckoutConflict():
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(AppStrings.orderConflict)));
        ref.read(checkoutProvider.notifier).dismiss();
      default:
        break;
    }
  }

  Future<void> _showDiffs(List<PriceDiff> diffs) async {
    final accepted = await showPriceChangesDialog(context, diffs);
    if (!mounted) return;
    final controller = ref.read(checkoutProvider.notifier);
    if (accepted) {
      controller.acceptCorrections();
    } else {
      controller.dismiss();
      context.go('/cart');
    }
  }

  List<Widget> _totals(CheckoutSummary summary) => [
    TotalRow(AppStrings.itemsTotal, summary.subtotal),
    if (summary.applied case final applied?)
      TotalRow(
        AppStrings.discountOf(
          AppStrings.localized(applied.offer.name, applied.offer.names),
        ),
        summary.discount,
        minus: true,
      ),
    if (_fulfillment == Fulfillment.delivery)
      TotalRow(AppStrings.deliveryFee, summary.deliveryFee),
    TotalRow(AppStrings.orderTotal, summary.total, strong: true),
  ];

  @override
  Widget build(BuildContext context) {
    ref.listen(checkoutProvider, _onState);
    final delivery = ref.watch(deliveryProvider);
    final int? fee = _fulfillment == Fulfillment.delivery
        ? switch (delivery) {
            DeliveryQuoted(:final quote) => quote.fee,
            _ => null,
          }
        : 0;
    final checkout = ref.watch(checkoutProvider);
    final sending = checkout is CheckoutSending;
    final cart = ref.watch(cartProvider);
    final menu = ref.watch(menuProvider).value;
    final coupon = couponOf(ref.watch(couponProvider));
    final summary = menu == null
        ? null
        : CheckoutSummary.of(
            cart: cart,
            menu: menu,
            offers: [...?ref.watch(activeOffersProvider).value, ?coupon],
            deliveryFee: fee,
            now: ref.read(clockProvider).now(),
          );
    _shownOffer = summary?.applied;
    String? message(String? key) => switch (key) {
      'name' => AppStrings.errorName,
      'phone' => AppStrings.errorPhone,
      'address' => AppStrings.errorAddress,
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.checkout)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: InputDecoration(labelText: AppStrings.name),
              validator: (v) => message(GuestValidation.name(v ?? '')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: InputDecoration(labelText: AppStrings.phone),
              validator: (v) => message(GuestValidation.phone(v ?? '')),
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.fulfillment,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            // Pickup and delivery (owner decision, OWNER_INPUTS 4).
            SegmentedButton<Fulfillment>(
              segments: [
                ButtonSegment(
                  value: Fulfillment.pickup,
                  label: Text(AppStrings.pickup),
                ),
                ButtonSegment(
                  value: Fulfillment.delivery,
                  label: Text(AppStrings.delivery),
                ),
              ],
              selected: {_fulfillment},
              onSelectionChanged: (s) => setState(() => _fulfillment = s.first),
            ),
            if (_fulfillment == Fulfillment.delivery) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                minLines: 2,
                maxLines: 4,
                autofillHints: const [AutofillHints.fullStreetAddress],
                decoration: InputDecoration(labelText: AppStrings.address),
                validator: (v) =>
                    message(GuestValidation.address(v ?? '', _fulfillment)),
              ),
              const SizedBox(height: 12),
              DeliveryLocation(state: delivery),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLength: 300,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(labelText: AppStrings.orderNotes),
            ),
            const SizedBox(height: 8),
            CouponField(
              basis: summary?.basis,
              applied: summary?.applied,
              feePending: _fulfillment == Fulfillment.delivery && fee == null,
            ),
            const SizedBox(height: 8),
            if (summary != null) ..._totals(summary),
            const SizedBox(height: 4),
            Text(
              AppStrings.paymentCash,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (checkout is CheckoutPending)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    AppStrings.pendingSend,
                    textAlign: TextAlign.center,
                  ),
                ),
              FilledButton(
                onPressed: cart.lines.isEmpty || sending ? null : _confirm,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(switch (checkout) {
                  CheckoutSending(checking: true) => AppStrings.checkingOrder,
                  CheckoutSending() => AppStrings.sendingOrder,
                  CheckoutPending() => AppStrings.retrySend,
                  _ => AppStrings.confirmOrder,
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
