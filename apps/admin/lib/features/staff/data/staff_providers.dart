import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_providers.dart';
import '../domain/staff_member.dart';
import '../domain/staff_repository.dart';
import 'firestore_staff.dart';

final _firestoreStaffProvider = Provider<FirestoreStaff>(
  (ref) => FirestoreStaff(ref.watch(firestoreProvider)),
);

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => ref.watch(_firestoreStaffProvider),
);

final staffRoleLookupProvider = Provider<StaffRoleLookup>(
  (ref) => ref.watch(_firestoreStaffProvider),
);

/// Every staff record, live (owner only).
final staffMembersProvider = StreamProvider<List<StaffMember>>(
  (ref) => ref.watch(staffRepositoryProvider).watch(),
);
