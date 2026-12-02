import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/core/analytics/analytics.dart';
import 'package:storefront/features/builder/domain/add_to_cart.dart';
import 'package:storefront/features/builder/domain/cart_writer.dart';

class _FakeCart implements CartWriter {
  final lines = <String, Selection>{};
  var _next = 0;

  @override
  bool hasLine(String lineId) => lines.containsKey(lineId);

  @override
  void add(Selection selection) => lines['l${_next++}'] = selection;

  @override
  void replace(String lineId, Selection selection) => lines[lineId] = selection;
}

class _RecordingAnalytics implements Analytics {
  final events = <(String, Map<String, Object>)>[];

  @override
  void event(String name, [Map<String, Object> params = const {}]) =>
      events.add((name, params));
}

void main() {
  const selection = Selection(
    productId: 'p1',
    categoryId: 'c1',
    definitionVersion: 1,
  );

  late _FakeCart cart;
  late _RecordingAnalytics analytics;
  late AddToCart addToCart;

  setUp(() {
    cart = _FakeCart();
    analytics = _RecordingAnalytics();
    addToCart = AddToCart(cart: cart, analytics: analytics);
  });

  test('a new item is added and reported with its value', () {
    expect(addToCart.commit(selection, total: 15000), CommitResult.added);
    expect(cart.lines.values, [selection]);
    expect(analytics.events.single.$1, 'add_to_cart');
    expect(analytics.events.single.$2, containsPair('value', 150.0));
    expect(analytics.events.single.$2, containsPair('source', 'builder'));
  });

  test('an unpriced item is reported without a value', () {
    addToCart.commit(selection);
    expect(analytics.events.single.$2.containsKey('value'), isFalse);
  });

  test('an edited line is updated in place, not added again (AC-18)', () {
    cart.add(selection);
    final edited = selection.copyWith(notes: 'no onion');
    expect(addToCart.commit(edited, lineId: 'l0'), CommitResult.lineUpdated);
    expect(cart.lines, {'l0': edited});
    expect(analytics.events, isEmpty);
  });

  test('an edited line that left the cart is added as a new item', () {
    expect(addToCart.commit(selection, lineId: 'gone'), CommitResult.added);
    expect(cart.lines.values, [selection]);
  });
}
