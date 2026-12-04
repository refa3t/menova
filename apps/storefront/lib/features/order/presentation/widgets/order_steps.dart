import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';

/// Horizontal progress: done steps filled, the current one ringed. Pickup
/// skips "On the way" and ends with "Picked up".
class OrderSteps extends StatelessWidget {
  const OrderSteps({super.key, required this.order});

  final Order order;

  /// The normal lifecycle, in order. `cancelled` is shown on its own.
  static const _flow = [
    OrderStatus.newOrder,
    OrderStatus.accepted,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.outForDelivery,
    OrderStatus.completed,
  ];

  static List<OrderStatus> stepsFor(Fulfillment f) => f == Fulfillment.pickup
      ? _flow.where((s) => s != OrderStatus.outForDelivery).toList()
      : _flow;

  @override
  Widget build(BuildContext context) {
    final fulfillment = order.customer.fulfillment;
    final steps = stepsFor(fulfillment);
    final current = steps.indexOf(order.status);
    // A finished order shows every step done.
    final doneUpTo = order.status == OrderStatus.completed
        ? steps.length
        : current;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, s) in steps.indexed)
          Expanded(
            child: _Step(
              index: i,
              label: AppStrings.orderStep(s, fulfillment),
              done: i < doneUpTo,
              current: i == current && i >= doneUpTo,
              before: i == 0 ? null : i <= current,
              after: i == steps.length - 1 ? null : i + 1 <= current,
            ),
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.label,
    required this.done,
    required this.current,
    required this.before,
    required this.after,
  });

  final int index;
  final String label;
  final bool done;
  final bool current;

  /// The connectors to the previous and next steps: filled, empty, or
  /// none (first and last step).
  final bool? before;
  final bool? after;

  static Widget _line(bool? filled) => Container(
    height: 2,
    color: switch (filled) {
      null => Colors.transparent,
      true => AppColors.primary,
      false => AppColors.border,
    },
  );

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.primary : AppColors.card,
        border: Border.all(
          color: done || current ? AppColors.primary : AppColors.border,
          width: 2,
        ),
        boxShadow: current
            ? const [BoxShadow(color: AppColors.primaryRing, spreadRadius: 4)]
            : null,
      ),
      child: done
          ? const Icon(Icons.check, size: 15, color: Colors.white)
          : Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 13,
                color: current ? AppColors.primary : AppColors.textMuted,
              ),
            ),
    );
    return Semantics(
      selected: current,
      child: Column(
        children: [
          SizedBox(
            height: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  children: [
                    Expanded(child: _line(before)),
                    const SizedBox(width: 26),
                    Expanded(child: _line(after)),
                  ],
                ),
                dot,
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: current ? AppColors.text : AppColors.textMuted,
              fontWeight: current ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
