import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/core/strings/app_strings.dart';
import 'package:storefront/features/order/presentation/order_status_view.dart';

// TEMP fixtures, not owner data.
const _item = OrderItem(
  lineId: 'l1',
  selection: Selection(
    productId: 'p1',
    categoryId: 'cat',
    definitionVersion: 1,
    sizeId: 'm',
    ingredients: {'cheese': 3, 'olive': 0},
  ),
  price: PriceBreakdown(
    lines: [],
    unitSubtotal: 13000,
    itemQty: 1,
    rounding: 0,
    total: 13000,
    ruleVersion: 1,
  ),
  productName: 'Supreme',
  sizeName: 'Medium',
  ingredientNames: {'cheese': 'Cheese', 'olive': 'Olive'},
  defaultQty: {'cheese': 1, 'olive': 1},
);

Order order(
  OrderStatus status,
  PaymentStatus pay,
  Fulfillment f, {
  List<OrderItem> items = const [],
}) => Order(
  id: 'req-abcdef123456',
  requestId: 'req-abcdef123456',
  payloadHash: 'h',
  customerUid: 'u',
  customer: GuestCustomer(
    name: 'TEMP',
    phone: '01000000000',
    fulfillment: f,
    address: f == Fulfillment.delivery ? 'TEMP street' : null,
    distanceMeters: f == Fulfillment.delivery ? 4600 : null,
  ),
  items: items,
  status: status,
  paymentStatus: pay,
  paymentMethod: PaymentMethod.cash,
  deliveryFee: f == Fulfillment.delivery ? 3000 : 0,
  total: 11500,
  definitionVersions: const {},
  rulesVersion: 1,
  createdAt: '2026-01-01T00:00:00Z',
);

Widget wrap(Order o, {AppLanguage language = AppLanguage.en}) {
  AppStrings.current = language;
  return MaterialApp(
    home: Directionality(
      textDirection: language.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(body: OrderStatusView(order: o)),
    ),
  );
}

void main() {
  tearDown(() => AppStrings.current = AppLanguage.en);

  // A tall phone so the whole page is built.
  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(375, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('shows reference and separate order and payment status', (
    tester,
  ) async {
    tall(tester);
    await tester.pumpWidget(
      wrap(
        order(
          OrderStatus.preparing,
          PaymentStatus.unpaid,
          Fulfillment.delivery,
        ),
      ),
    );
    expect(find.text(AppStrings.orderReceived), findsOneWidget);
    expect(find.text('#EF123456'), findsOneWidget);
    expect(
      find.text(AppStrings.paymentStatus(PaymentStatus.unpaid)),
      findsOneWidget,
    );
    expect(find.text(AppStrings.cashOnDelivery), findsOneWidget);
    // The status card and the current step.
    expect(
      find.text(AppStrings.orderStatus(OrderStatus.preparing)),
      findsNWidgets(2),
    );
    expect(
      find.text(
        AppStrings.orderStep(OrderStatus.outForDelivery, Fulfillment.delivery),
      ),
      findsOneWidget,
    );
    expect(find.text(AppStrings.price(11500)), findsOneWidget);
    expect(find.text(AppStrings.deliveryTo), findsOneWidget);
    expect(find.textContaining('TEMP street'), findsOneWidget);
    expect(find.text(AppStrings.backToMenu), findsOneWidget);
  });

  testWidgets('lists what was ordered from the frozen snapshot', (
    tester,
  ) async {
    tall(tester);
    await tester.pumpWidget(
      wrap(
        order(
          OrderStatus.accepted,
          PaymentStatus.unpaid,
          Fulfillment.pickup,
          items: const [_item],
        ),
      ),
    );
    expect(find.text('1 × Supreme'), findsOneWidget);
    expect(find.text('Medium · + Cheese ×2 · No Olive'), findsOneWidget);
    expect(find.text(AppStrings.price(13000)), findsNWidgets(2));
  });

  testWidgets('pickup orders skip the delivery step; cancelled is explicit', (
    tester,
  ) async {
    tall(tester);
    await tester.pumpWidget(
      wrap(order(OrderStatus.ready, PaymentStatus.paid, Fulfillment.pickup)),
    );
    expect(
      find.text(
        AppStrings.orderStep(OrderStatus.outForDelivery, Fulfillment.pickup),
      ),
      findsNothing,
    );
    expect(find.text('Ready for pickup'), findsOneWidget);
    expect(find.text('Picked up'), findsOneWidget);
    expect(find.text(AppStrings.cashAtPickup), findsOneWidget);
    await tester.pumpWidget(
      wrap(
        order(
          OrderStatus.cancelled,
          PaymentStatus.refunded,
          Fulfillment.pickup,
        ),
      ),
    );
    expect(find.text(AppStrings.orderCancelled), findsOneWidget);
    expect(find.text(AppStrings.liveUpdates), findsNothing);
  });

  testWidgets('Arabic renders right to left with Arabic labels', (
    tester,
  ) async {
    tall(tester);
    await tester.pumpWidget(
      wrap(
        order(OrderStatus.newOrder, PaymentStatus.unpaid, Fulfillment.pickup),
        language: AppLanguage.ar,
      ),
    );
    expect(find.text('تم استلام طلبك'), findsOneWidget);
    expect(find.text('نقداً عند الاستلام'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
