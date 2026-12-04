import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/order_transitions.dart';
import 'order_providers.dart';

/// Buttons for the next allowed status (P1-F04), full width with cancel
/// in outlined red, then [trailing] (the print button); payment actions
/// (P1-F05) on a lighter second row so they are not confused with status.
class OrderActionBar extends ConsumerStatefulWidget {
  const OrderActionBar({super.key, required this.order, this.trailing});

  final Order order;

  /// Shown at the end of the status row.
  final Widget? trailing;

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
    final statuses = nextStatuses(order);
    final payments = nextPaymentStatuses(order.paymentStatus);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final s in statuses) ...[
              Expanded(
                child: _StatusButton(
                  status: s,
                  onPressed: _busy ? null : () => _setStatus(s),
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (widget.trailing case final t?)
              statuses.isEmpty ? Expanded(child: t) : t,
          ],
        ),
        if (payments.isNotEmpty)
          Wrap(
            spacing: 4,
            children: [
              for (final p in payments)
                TextButton(
                  onPressed: _busy ? null : () => _setPayment(p),
                  style: TextButton.styleFrom(minimumSize: minTouch),
                  child: Text(AppStrings.markPayment(p)),
                ),
            ],
          ),
      ],
    );
  }
}

/// A filled button for moving forward; an outlined red one for cancelling.
/// The label shrinks rather than wraps in a narrow column.
class _StatusButton extends StatelessWidget {
  const _StatusButton({required this.status, required this.onPressed});

  final OrderStatus status;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(AppStrings.actionFor(status)),
    );
    if (status == OrderStatus.cancelled) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: minTouch,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          foregroundColor: AppColors.error,
        ),
        child: label,
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: minTouch,
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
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
