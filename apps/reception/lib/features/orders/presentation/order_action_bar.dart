import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../domain/order_transitions.dart';
import 'order_providers.dart';

/// Buttons for the next allowed status and for payment (P1-F04, P1-F05).
class OrderActionBar extends ConsumerStatefulWidget {
  const OrderActionBar({super.key, required this.order});

  final Order order;

  @override
  ConsumerState<OrderActionBar> createState() => _OrderActionBarState();
}

class _OrderActionBarState extends ConsumerState<OrderActionBar> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(AppStrings.actionFailed)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setStatus(OrderStatus to) async {
    String? reason;
    if (to == OrderStatus.cancelled) {
      reason = await showDialog<String>(
        context: context,
        builder: (_) => const CancelReasonDialog(),
      );
      if (reason == null) return;
    }
    final commands = ref.read(orderCommandsProvider);
    await _run(() => commands.setStatus(widget.order, to, reason: reason));
  }

  void _setPayment(PaymentStatus to) {
    final commands = ref.read(orderCommandsProvider);
    _run(() => commands.setPayment(widget.order, to));
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final s in nextStatuses(order))
          _StatusButton(
            status: s,
            onPressed: _busy ? null : () => _setStatus(s),
          ),
        for (final p in nextPaymentStatuses(order.paymentStatus))
          TextButton(
            onPressed: _busy ? null : () => _setPayment(p),
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            child: Text(AppStrings.markPayment(p)),
          ),
      ],
    );
  }
}

/// A filled button for moving forward; an outlined red one for cancelling.
class _StatusButton extends StatelessWidget {
  const _StatusButton({required this.status, required this.onPressed});

  final OrderStatus status;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = Text(AppStrings.actionFor(status));
    if (status == OrderStatus.cancelled) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        child: label,
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
      child: label,
    );
  }
}

/// Asks why the order is cancelled; pops the trimmed reason (two letters
/// at least), or nothing when staff go back.
class CancelReasonDialog extends StatefulWidget {
  const CancelReasonDialog({super.key});

  @override
  State<CancelReasonDialog> createState() => _CancelReasonDialogState();
}

class _CancelReasonDialogState extends State<CancelReasonDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    final r = _reason.text.trim();
    if (r.length >= 2) Navigator.pop(context, r);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.cancelOrder),
      content: TextField(
        controller: _reason,
        autofocus: true,
        decoration: const InputDecoration(labelText: AppStrings.cancelReason),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(AppStrings.back),
        ),
        FilledButton(
          onPressed: _confirm,
          child: const Text(AppStrings.confirmCancel),
        ),
      ],
    );
  }
}
