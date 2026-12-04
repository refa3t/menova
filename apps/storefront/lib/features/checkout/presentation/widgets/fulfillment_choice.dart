import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../checkout_providers.dart';

/// Pick up or delivery as two large cards with a one-line hint (owner
/// decision, OWNER_INPUTS 4).
class FulfillmentChoice extends ConsumerWidget {
  const FulfillmentChoice({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final Fulfillment value;
  final ValueChanged<Fulfillment> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(deliveryRatesProvider).value;
    final deliveryHint = rates == null
        ? AppStrings.deliveryHintGeneric
        : AppStrings.deliveryHint(rates.perKm, rates.minFee);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ChoiceCard(
              icon: Icons.storefront_outlined,
              title: AppStrings.pickup,
              hint: AppStrings.pickupHint,
              selected: value == Fulfillment.pickup,
              onTap: () => onChanged(Fulfillment.pickup),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ChoiceCard(
              icon: Icons.delivery_dining_outlined,
              title: AppStrings.delivery,
              hint: deliveryHint,
              selected: value == Fulfillment.delivery,
              onTap: () => onChanged(Fulfillment.delivery),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.panel);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryTint : AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2.5 : 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: selected ? AppColors.primary : AppColors.text,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(hint, style: AppText.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
