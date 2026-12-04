import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/delivery_quote.dart';
import 'delivery_controller.dart';

/// Delivery pricing from the guest's location: a button, then the road
/// distance and fee, or why it could not be priced.
class DeliveryLocation extends ConsumerWidget {
  const DeliveryLocation({super.key, required this.state});

  final DeliveryState state;

  static String _errorText(DeliveryError error) => switch (error) {
    DeliveryError.denied => AppStrings.locationDenied,
    DeliveryError.unavailable => AppStrings.locationUnavailable,
    DeliveryError.routeFailed => AppStrings.routeFailed,
    DeliveryError.outOfRange => AppStrings.outOfRange,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(deliveryProvider.notifier);
    final (String? info, bool error) = switch (state) {
      DeliveryQuoted(:final quote) => (
        '${AppStrings.deliveryDistance(quote.distanceMeters)} · '
            '${AppStrings.deliveryFee} ${AppStrings.price(quote.fee)}',
        false,
      ),
      DeliveryFailed(:final error) => (_errorText(error), true),
      _ => (null, false),
    };
    final locating = state is DeliveryLocating;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: locating ? null : controller.locate,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          icon: locating
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
          label: Text(
            locating
                ? AppStrings.locating
                : state is DeliveryQuoted
                ? AppStrings.relocate
                : AppStrings.useMyLocation,
          ),
        ),
        if (info != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: error
                ? Text(info, style: const TextStyle(color: AppColors.error))
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.panel),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check,
                          size: 18,
                          color: AppColors.done,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(info)),
                      ],
                    ),
                  ),
          ),
      ],
    );
  }
}
