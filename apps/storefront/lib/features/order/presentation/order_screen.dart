import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/top_bar.dart';
import 'order_providers.dart';
import 'order_status_view.dart';

class OrderScreen extends ConsumerWidget {
  const OrderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    return Scaffold(
      appBar: const TopBar(),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(AppStrings.orderLoadError)),
        data: (o) => o == null
            ? Center(child: Text(AppStrings.orderNotFound))
            : OrderStatusView(order: o),
      ),
    );
  }
}
