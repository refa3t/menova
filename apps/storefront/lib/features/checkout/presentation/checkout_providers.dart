import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage_providers.dart';
import '../../delivery/presentation/delivery_providers.dart';
import '../data/guest_storage.dart';
import '../data/pending_request_store.dart';
import '../domain/guest_identity.dart';
import '../domain/order_gateway.dart';

/// Who the guest is; provided by `main` (Anonymous Auth).
final guestIdentityProvider = Provider<GuestIdentity>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// Where orders are written; provided by `main` (Firestore).
final orderGatewayProvider = Provider<OrderGateway>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

final pendingRequestStoreProvider = Provider<PendingRequestStore>(
  (ref) => PendingRequestStore(ref.watch(keyValueStoreProvider)),
);

final guestStorageProvider = Provider<GuestStorage>(
  (ref) => GuestStorage(ref.watch(keyValueStoreProvider)),
);

/// The store's delivery rates, for the hint on the delivery choice. A
/// generic hint shows while loading or if they cannot be read.
final deliveryRatesProvider = FutureProvider.autoDispose<DeliverySettings>(
  (ref) async =>
      (await ref.watch(storeSettingsRepositoryProvider).load()).delivery,
);
