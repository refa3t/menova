import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/back_link.dart';
import '../../../core/widgets/section_title.dart';
import '../../../core/widgets/top_bar.dart';
import '../../../core/widgets/total_row.dart';
import '../../cart/domain/cart_line_view.dart';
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
import 'widgets/fulfillment_choice.dart';
import 'widgets/order_review_card.dart';
import 'widgets/place_order_button.dart';
import 'widgets/price_changes_dialog.dart';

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

  void _back() => context.canPop() ? context.pop() : context.go('/cart');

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

    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= AppLayout.desktop;
    final gutter = AppLayout.gutter(width);

    final details = <Widget>[
      SectionTitle(icon: Icons.person_outline, title: AppStrings.yourDetails),
      TextFormField(
        controller: _name,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        decoration: InputDecoration(labelText: AppStrings.name),
        validator: (v) => message(GuestValidation.name(v ?? '')),
      ),
      const SizedBox(height: 10),
      TextFormField(
        controller: _phone,
        keyboardType: TextInputType.phone,
        textDirection: TextDirection.ltr,
        autofillHints: const [AutofillHints.telephoneNumber],
        decoration: InputDecoration(labelText: AppStrings.phone),
        validator: (v) => message(GuestValidation.phone(v ?? '')),
      ),
      SectionTitle(
        icon: Icons.shopping_bag_outlined,
        title: AppStrings.fulfillment,
      ),
      // Pickup and delivery (owner decision, OWNER_INPUTS 4).
      FulfillmentChoice(
        value: _fulfillment,
        onChanged: (f) => setState(() => _fulfillment = f),
      ),
      if (_fulfillment == Fulfillment.delivery) ...[
        const SizedBox(height: 10),
        TextFormField(
          controller: _address,
          minLines: 2,
          maxLines: 4,
          autofillHints: const [AutofillHints.fullStreetAddress],
          decoration: InputDecoration(labelText: AppStrings.address),
          validator: (v) =>
              message(GuestValidation.address(v ?? '', _fulfillment)),
        ),
        const SizedBox(height: 10),
        DeliveryLocation(state: delivery),
      ],
    ];
    final views = menu == null
        ? const <CartLineView>[]
        : [for (final l in cart.lines) CartLineView.resolve(l, menu)];
    final review = <Widget>[
      SectionTitle(
        icon: Icons.receipt_long_outlined,
        title: AppStrings.yourOrderOf(cart.itemCount),
      ),
      OrderReviewCard(
        lines: views,
        notes: TextFormField(
          controller: _notes,
          maxLength: 300,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: AppStrings.orderNotes),
        ),
        coupon: CouponField(
          basis: summary?.basis,
          applied: summary?.applied,
          feePending: _fulfillment == Fulfillment.delivery && fee == null,
        ),
        totals: [if (summary != null) ..._totals(summary)],
      ),
    ];
    final button = PlaceOrderButton(
      state: checkout,
      total: summary?.total,
      onPressed: cart.lines.isEmpty ? null : _confirm,
    );
    final title = Text(AppStrings.checkout, style: AppText.pageTitle);

    return Scaffold(
      appBar: TopBar(onBack: _back),
      body: Form(
        key: _form,
        child: wide
            ? Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.maxWidth,
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 32),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              BackLink(
                                label: AppStrings.backToCart,
                                onTap: _back,
                              ),
                              const SizedBox(height: 6),
                              title,
                              ...details,
                            ],
                          ),
                        ),
                        const SizedBox(width: 28),
                        SizedBox(
                          width: AppLayout.summaryWidth + 60,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 52),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ...review,
                                const SizedBox(height: 12),
                                button,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 16),
                children: [title, ...details, ...review],
              ),
      ),
      bottomNavigationBar: wide
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: AppColors.page,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(gutter, 10, gutter, 14),
                  child: button,
                ),
              ),
            ),
    );
  }
}
