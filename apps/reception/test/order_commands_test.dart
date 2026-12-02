import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reception/core/strings/app_strings.dart';
import 'package:reception/core/time/clock.dart';
import 'package:reception/features/auth/data/firebase_staff_auth.dart';
import 'package:reception/features/orders/data/firestore_order_actions.dart';
import 'package:reception/features/orders/domain/order_change.dart';
import 'package:reception/features/orders/domain/order_commands.dart';
import 'package:reception/features/orders/presentation/order_action_bar.dart';

import 'fakes.dart';
import 'orders_test.dart' show order;

// A local time; the log entry is written in UTC.
final at = DateTime.utc(2026, 1, 1, 12, 30).toLocal();
const atWire = '2026-01-01T12:30:00.000Z';

void main() {
  group('OrderChange', () {
    test('a status change carries its wire value and log entry', () {
      final c = OrderChange.status(
        OrderStatus.cancelled,
        by: 'u1',
        at: at,
        reason: 'TEMP out of stock',
      );
      expect(c.field, 'status');
      expect(c.value, OrderStatus.cancelled.wire);
      expect(c.entry.field, 'status');
      expect(c.entry.value, OrderStatus.cancelled.wire);
      expect(c.entry.by, 'u1');
      expect(c.entry.at, atWire);
      expect(c.entry.reason, 'TEMP out of stock');
    });

    test('a payment change uses the payment field and no reason', () {
      final c = OrderChange.payment(PaymentStatus.paid, by: 'u1', at: at);
      expect(c.field, 'paymentStatus');
      expect(c.value, 'paid');
      expect(c.entry.reason, isNull);
      expect(c.entry.at, atWire);
    });
  });

  test('commands record the signed-in staff member and the clock', () async {
    final actions = FakeOrderActions();
    final commands = OrderCommands(
      actions: actions,
      staff: const FakeStaffIdentity('u7'),
      clock: FakeClock(at),
    );
    final o = order('o1', OrderStatus.newOrder);
    await commands.setStatus(o, OrderStatus.accepted);
    await commands.setPayment(o, PaymentStatus.paid);
    expect([for (final (id, c) in actions.applied) (id, c.field, c.value)], [
      ('o1', 'status', OrderStatus.accepted.wire),
      ('o1', 'paymentStatus', 'paid'),
    ]);
    expect(actions.applied.every((a) => a.$2.entry.by == 'u7'), isTrue);
  });

  group('action bar', () {
    late FakeOrderActions actions;

    Future<void> pumpBar(WidgetTester tester, OrderStatus status) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: [
              orderActionsProvider.overrideWithValue(actions),
              staffIdentityProvider.overrideWithValue(
                const FakeStaffIdentity(),
              ),
              clockProvider.overrideWithValue(FakeClock(at)),
            ],
            child: MaterialApp(
              home: Scaffold(body: OrderActionBar(order: order('o', status))),
            ),
          ),
        );

    setUp(() => actions = FakeOrderActions());

    testWidgets('shows only the allowed next steps and applies one', (
      tester,
    ) async {
      await pumpBar(tester, OrderStatus.newOrder);
      expect(find.text(AppStrings.actionFor(OrderStatus.ready)), findsNothing);
      await tester.tap(find.text(AppStrings.actionFor(OrderStatus.accepted)));
      await tester.pump();
      final (id, change) = actions.applied.single;
      expect(id, 'o');
      expect(change.value, OrderStatus.accepted.wire);
      expect(change.entry.by, 'staff-uid');
    });

    testWidgets('cancelling asks for a reason of two letters at least', (
      tester,
    ) async {
      await pumpBar(tester, OrderStatus.newOrder);
      await tester.tap(find.text(AppStrings.actionFor(OrderStatus.cancelled)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), ' x ');
      await tester.tap(find.text(AppStrings.confirmCancel));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'too short');
      await tester.enterText(find.byType(TextField), '  TEMP no stock ');
      await tester.tap(find.text(AppStrings.confirmCancel));
      await tester.pumpAndSettle();
      expect(actions.applied.single.$2.entry.reason, 'TEMP no stock');
    });

    testWidgets('going back from the reason cancels nothing', (tester) async {
      await pumpBar(tester, OrderStatus.accepted);
      await tester.tap(find.text(AppStrings.actionFor(OrderStatus.cancelled)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.back));
      await tester.pumpAndSettle();
      expect(actions.applied, isEmpty);
    });

    testWidgets('payment is its own action; a failure says so', (
      tester,
    ) async {
      await pumpBar(tester, OrderStatus.ready);
      await tester.tap(find.text(AppStrings.markPayment(PaymentStatus.paid)));
      await tester.pump();
      expect(actions.applied.single.$2.field, 'paymentStatus');

      actions.failWith = StateError('TEMP rejected');
      await tester.tap(find.text(AppStrings.markPayment(PaymentStatus.paid)));
      await tester.pump();
      expect(find.text(AppStrings.actionFailed), findsOneWidget);
    });
  });
}
