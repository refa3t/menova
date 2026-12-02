import 'package:core/core.dart';

import '../../../core/strings/app_strings.dart';
import '../../audit/domain/audited_change.dart';

/// Where the store settings live; the order rules price every new delivery
/// from this document.
const storeSettingsPath = 'settings/store';

/// The store settings typed in the form (P3-05), or null when a number does
/// not read or is out of range. Money is in pounds, [maxKm] in kilometres.
StoreSettings? parseStoreSettings({
  required String lat,
  required String lng,
  required String perKm,
  required String minFee,
  required String maxKm,
  required int dayEndHour,
}) {
  final latitude = double.tryParse(lat.trim());
  final longitude = double.tryParse(lng.trim());
  final perKmFee = AppStrings.parseEgp(perKm);
  final minimumFee = AppStrings.parseEgp(minFee);
  final maxKilometres = double.tryParse(maxKm.trim());
  if (latitude == null ||
      longitude == null ||
      latitude.abs() > 90 ||
      longitude.abs() > 180 ||
      perKmFee == null ||
      minimumFee == null ||
      maxKilometres == null ||
      maxKilometres <= 0) {
    return null;
  }
  return StoreSettings(
    location: LatLng(latitude, longitude),
    delivery: DeliverySettings(
      perKm: perKmFee,
      minFee: minimumFee,
      maxDistanceMeters: (maxKilometres * 1000).round(),
    ),
    dayEndHour: dayEndHour,
  );
}

/// The audited save of the store settings from [before] to [after].
AuditedChange storeSettingsChange(StoreSettings before, StoreSettings after) =>
    AuditedChange(
      action: 'saveStoreSettings',
      path: storeSettingsPath,
      before: before.toJson(),
      after: after.toJson(),
    );
