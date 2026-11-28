import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reception/core/strings/app_strings.dart';
import 'package:reception/features/orders/presentation/order_labels.dart';

import 'orders_test.dart' show order;

void main() {
  final o = order('req-12345678', OrderStatus.newOrder);
  final item = o.items.single;

  test('item labels read the frozen names', () {
    expect(item.title, '1 × TEMP pizza');
    expect(item.choices, 'كبير · رفيعة');
    expect(item.extraLabel('cheese', 1), '+ جبنة');
    expect(item.extraLabel('cheese', 2), '+ جبنة ×2');
    expect(item.extraLabel('unknown', 1), '+ unknown');
    expect(item.withoutLabel('olive'), '${AppStrings.without} زيتون');
    expect(item.notesLabel, '${AppStrings.notes}: TEMP note');
  });

  test('order labels are null when there is nothing to say', () {
    expect(o.notesLabel, isNull);
    expect(o.discountLabel, isNull);
    expect(AppStrings.reference(o.id), '#12345678');
  });
}
