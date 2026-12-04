import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';

/// Google Maps search link for a guest's location.
Uri mapUri(LatLng at) => Uri.parse(
  'https://www.google.com/maps/search/?api=1&query=${at.lat},${at.lng}',
);

/// The guest in a soft box: name and phone, address, road distance and a
/// map link. Pickup or delivery shows as a tag in the card's header.
class OrderCustomerDetails extends StatelessWidget {
  const OrderCustomerDetails({super.key, required this.customer});

  final GuestCustomer customer;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.box),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontSize: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              children: [
                Text(
                  c.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(c.phone, textDirection: TextDirection.ltr),
              ],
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
                  icon: const Icon(Icons.place_outlined),
                  label: const Text(AppStrings.openMap),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
