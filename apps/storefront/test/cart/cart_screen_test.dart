// The cart page (P0-08 b). TEMP fixtures, not owner data.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/core/storage/storage_providers.dart';
import 'package:storefront/core/strings/app_strings.dart';
import 'package:storefront/features/cart/presentation/cart_providers.dart';
import 'package:storefront/features/cart/presentation/cart_screen.dart';
import 'package:storefront/features/menu/domain/menu.dart';
import 'package:storefront/features/menu/presentation/menu_providers.dart';

import '../helpers/fakes.dart';
import '../helpers/screen_harness.dart';
import 'cart_test.dart' show menu, sel;

ProviderContainer _container({Menu? m}) {
  final c = ProviderContainer(
    overrides: [
      keyValueStoreProvider.overrideWithValue(InMemoryKeyValueStore()),
      menuProvider.overrideWith((ref) async => m ?? menu()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  for (final width in [375.0, 1280.0]) {
    for (final language in AppLanguage.values) {
      testWidgets('lines, chips and totals at $width px in ${language.code}', (
        tester,
      ) async {
        setViewport(tester, width);
        final c = _container();
        // Pepper ×2 above the default, olive removed: 100 + 2 × 15 = 130.
        c.read(cartProvider.notifier).add(sel({'cheese': 1, 'pepper': 2}));
        await pumpPage(tester, c, const CartScreen(), language: language);

        expect(tester.takeException(), isNull);
        expect(find.text(AppStrings.yourCart), findsOneWidget);
        expect(find.text('+ n_pepper ×2'), findsOneWidget);
        // "No" and the struck-through name are one rich text.
        expect(
          find.text('${AppStrings.without} n_olive', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.text(AppStrings.withAmount(AppStrings.checkout, 13000)),
          findsOneWidget,
        );
        expect(find.text(AppStrings.totalSoFar), findsOneWidget);
        expect(find.text(AppStrings.atCheckout), findsOneWidget);
      });
    }
  }

  testWidgets('the stepper changes the quantity and shows the unit price', (
    tester,
  ) async {
    setViewport(tester, 375);
    final c = _container();
    c.read(cartProvider.notifier).add(sel({'cheese': 1, 'olive': 1}));
    await pumpPage(tester, c, const CartScreen());

    await tester.tap(find.byTooltip(AppStrings.add));
    await tester.pumpAndSettle();
    expect(c.read(cartProvider).lines.single.qty, 2);
    expect(find.text(AppStrings.eachPrice(10000)), findsOneWidget);
    expect(find.text(AppStrings.itemCount(2)), findsOneWidget);
    // Every touch target is at least 44 px.
    for (final b in tester.widgetList<IconButton>(find.byType(IconButton))) {
      final size = tester.getSize(find.byWidget(b));
      expect(size.width >= 44 && size.height >= 44, isTrue);
    }
  });

  testWidgets('checkout opens the checkout page; remove empties the cart', (
    tester,
  ) async {
    setViewport(tester, 375);
    final c = _container();
    c.read(cartProvider.notifier).add(sel({'cheese': 1, 'olive': 1}));
    await pumpPage(tester, c, const CartScreen());

    await tester.tap(find.text(AppStrings.delete));
    await tester.pumpAndSettle();
    expect(c.read(cartProvider).lines, isEmpty);
    expect(find.text(AppStrings.cartEmpty), findsOneWidget);
    expect(find.text(AppStrings.backToMenu), findsOneWidget);

    c.read(cartProvider.notifier).add(sel({'cheese': 1, 'olive': 1}));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(AppStrings.withAmount(AppStrings.checkout, 10000)),
    );
    await tester.pumpAndSettle();
    expect(find.text('route:checkout'), findsOneWidget);
  });

  testWidgets('an unavailable line blocks checkout with the reason', (
    tester,
  ) async {
    setViewport(tester, 375);
    final c = _container(m: menu(pepperAvailable: false));
    c.read(cartProvider.notifier).add(sel({'cheese': 1, 'pepper': 1}));
    await pumpPage(tester, c, const CartScreen());

    expect(find.text(AppStrings.lineUnavailable), findsOneWidget);
    expect(find.text(AppStrings.cartHasUnavailable), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(
        FilledButton,
        AppStrings.withAmount(AppStrings.checkout, 0),
      ),
    );
    expect(button.onPressed, isNull);
  });
}
