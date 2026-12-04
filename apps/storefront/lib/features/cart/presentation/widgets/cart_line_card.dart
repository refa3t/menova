import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_card.dart';
import '../../domain/cart_line_view.dart';
import '../cart_providers.dart';
import 'line_chips.dart';
import 'qty_stepper.dart';

/// One cart line as a card: an 84 px preview, the name and line price, its
/// choices as chips, notes or the unit price, then the stepper, Edit and
/// Remove. [wide] keeps the actions inside the text column (desktop).
class CartLineCard extends ConsumerWidget {
  const CartLineCard({
    super.key,
    required this.view,
    required this.preview,
    this.wide = false,
  });

  final CartLineView view;
  final Widget? preview;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final line = view.line;
    final notes = line.selection.notes;
    final unit = line.qty > 1 ? view.unitPrice : null;
    final note = notes.isNotEmpty
        ? _Note(icon: Icons.edit_note, text: notes)
        : unit != null
        ? _Note(text: AppStrings.eachPrice(unit))
        : null;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                view.product == null
                    ? AppStrings.productNotFound
                    : AppStrings.localized(
                        view.product!.name,
                        view.product!.names,
                      ),
                style: TextStyle(
                  fontSize: wide ? 17 : 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              view.price == null ? '—' : AppStrings.price(view.price!.total),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        LineChips(view: view, split: !wide),
        if (!wide && note != null) note,
        if (!view.available)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              AppStrings.lineUnavailable,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        if (wide)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Expanded(child: note ?? const SizedBox.shrink()),
                _Actions(view: view),
              ],
            ),
          ),
      ],
    );
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 84,
                height: 84,
                clipBehavior: Clip.antiAlias,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                ),
                // The whole product fits the square (no crop).
                child: FittedBox(
                  child: SizedBox.square(dimension: 72, child: preview),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: info),
            ],
          ),
          if (!wide)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: _Actions(view: view, spread: true),
            ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 4),
          ],
          Flexible(child: Text(text, style: AppText.muted)),
        ],
      ),
    );
  }
}

/// Stepper, Edit and Remove; [spread] pushes Edit/Remove to the end.
class _Actions extends ConsumerWidget {
  const _Actions({required this.view, this.spread = false});

  final CartLineView view;
  final bool spread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.read(cartProvider.notifier);
    final line = view.line;
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (view.product != null)
          TextButton.icon(
            onPressed: () => context.push(
              '/product/${view.product!.id}?line=${line.lineId}',
            ),
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(AppStrings.edit),
          ),
        TextButton.icon(
          onPressed: () => cart.remove(line.lineId),
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            foregroundColor: AppColors.textMuted,
          ),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text(AppStrings.delete),
        ),
      ],
    );
    return Row(
      mainAxisSize: spread ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        QtyStepper(
          qty: line.qty,
          onChanged: (q) => cart.setQty(line.lineId, q),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: buttons,
          ),
        ),
      ],
    );
  }
}
