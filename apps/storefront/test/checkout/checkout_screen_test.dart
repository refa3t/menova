// The checkout page (P0-08 c). TEMP fixtures, not owner data.
import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/core/storage/storage_providers.dart';
import 'package:storefront/core/strings/app_strings.dart';
import 'package:storefront/features/cart/presentation/cart_providers.dart';
import 'package:storefront/features/checkout/presentation/checkout_providers.dart';
import 'package:storefront/features/checkout/presentation/checkout_screen.dart';
import 'package:storefront/features/checkout/presentation/checkout_state.dart';
import 'package:storefront/features/checkout/presentation/widgets/place_order_button.dart';
import 'package:storefront/features/menu/presentation/menu_providers.dart';

import '../cart/cart_test.dart' show menu, sel;
import '../helpers/fakes.dart';
import '../helpers/screen_harness.dart';

ProviderContainer _container() {
  final c = ProviderContainer(
    overrides: [
      keyValueStoreProvider.overrideWithValue(InMemoryKeyValueStore()),
      menuProvider.overrideWith((ref) async => menu()),
      deliveryRatesProvider.overrideWith(
        (ref) async => const DeliverySettings(
          perKm: 600,
          minFee: 2500,
          maxDistanceMeters: 15000,
        ),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  for (final width in [375.0, 1280.0]) {
    for (final language in AppLanguage.values) {
      testWidgets('sections, summary and total at $width px in '
          '${language.code}', (tester) async {
        setViewport(tester, width, 2000);
        final c = _container();
        c.read(cartProvider.notifier).add(sel({'cheese': 1, 'pepper': 1}));
        await pumpPage(tester, c, const CheckoutScreen(), language: language);

        expect(tester.takeException(), isNull);
        expect(find.text(AppStrings.yourDetails), findsOneWidget);
        expect(find.text(AppStrings.fulfillment), findsOneWidget);
        expect(find.text(AppStrings.yourOrderOf(1)), findsOneWidget);
        expect(find.text(AppStrings.qtyTimes(1, 'P')), findsOneWidget);
        expect(
          find.text(
            [
              'صغير', // the fixture size's name
              AppStrings.extraLabel('n_pepper', 1),
              AppStrings.withoutLabel('n_olive'),
            ].join(' · '),
          ),
          findsOneWidget,
        );
        // Pickup by default: the button carries the total, EGP 115.
        expect(
          find.text(AppStrings.withAmount(AppStrings.confirmOrder, 11500)),
          findsOneWidget,
        );
        expect(find.text(AppStrings.deliveryHint(600, 2500)), findsOneWidget);
      });
    }
  }

  testWidgets('delivery reveals the address and waits for the fee', (
    tester,
  ) async {
    setViewport(tester, 375, 2000);
    final c = _container();
    c.read(cartProvider.notifier).add(sel({'cheese': 1, 'olive': 1}));
    await pumpPage(tester, c, const CheckoutScreen());
    expect(find.text(AppStrings.address), findsNothing);

    await tester.tap(find.text(AppStrings.delivery));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.address), findsOneWidget);
    expect(find.text(AppStrings.useMyLocation), findsOneWidget);
    // No fee yet: the total is unknown, so the button shows no amount.
    expect(find.text(AppStrings.confirmOrder), findsOneWidget);
    expect(find.text(AppStrings.deliveryFee), findsOneWidget);
  });

  group('place order button keeps the sending states', () {
    Future<void> pump(WidgetTester tester, CheckoutState state) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PlaceOrderButton(
                state: state,
                total: 61500,
                onPressed: () {},
              ),
            ),
          ),
        );

    FilledButton button(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byType(FilledButton));

    testWidgets('idle shows the total', (tester) async {
      await pump(tester, const CheckoutIdle());
      expect(
        find.text(AppStrings.withAmount(AppStrings.confirmOrder, 61500)),
        findsOneWidget,
      );
      expect(button(tester).onPressed, isNotNull);
    });

    testWidgets('sending and checking are locked', (tester) async {
      await pump(tester, const CheckoutSending(checking: false));
      expect(find.text(AppStrings.sendingOrder), findsOneWidget);
      expect(button(tester).onPressed, isNull);
      await pump(tester, const CheckoutSending(checking: true));
      expect(find.text(AppStrings.checkingOrder), findsOneWidget);
      expect(button(tester).onPressed, isNull);
    });

    testWidgets('waiting to send offers Try again', (tester) async {
      await pump(tester, const CheckoutPending());
      expect(find.text(AppStrings.pendingSend), findsOneWidget);
      expect(find.text(AppStrings.retrySend), findsOneWidget);
      expect(button(tester).onPressed, isNotNull);
      expect(tester.getSize(find.byType(FilledButton)).height, 52);
    });
  });
}
