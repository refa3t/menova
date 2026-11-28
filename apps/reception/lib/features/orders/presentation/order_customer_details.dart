import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/strings/app_strings.dart';

/// Google Maps search link for a guest's location.
Uri mapUri(LatLng at) => Uri.parse(
  'https://www.google.com/maps/search/?api=1&query=${at.lat},${at.lng}',
);

/// Pickup or delivery, name and phone, address, distance and a map link.
class OrderCustomerDetails extends StatelessWidget {
  const OrderCustomerDetails({super.key, required this.customer});

  final GuestCustomer customer;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${AppStrings.fulfillment(c.fulfillment)} · ${c.name} · ${c.phone}',
        ),
        if (c.address case final address?) Text(address),
        if (c.distanceMeters case final meters?)
          Text(AppStrings.distance(meters)),
        if (c.location case final at?)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () =>
                  launchUrl(mapUri(at), webOnlyWindowName: '_blank'),
              icon: const Icon(Icons.map_outlined),
              label: const Text(AppStrings.openMap),
            ),
          ),
      ],
    );
  }
}
