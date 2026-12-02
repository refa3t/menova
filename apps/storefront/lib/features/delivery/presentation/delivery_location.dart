import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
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
    final theme = Theme.of(context);
    final (String? info, bool error) = switch (state) {
      DeliveryQuoted(:final quote) => (
        '${AppStrings.deliveryDistance(quote.distanceMeters)} · '
            '${AppStrings.deliveryFee}: ${AppStrings.price(quote.fee)}',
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
            child: Text(
              info,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: error ? theme.colorScheme.error : null,
              ),
            ),
          ),
      ],
    );
  }
}
