import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_staff_auth.dart';
import '../data/firestore_staff_records.dart';
import '../domain/staff_access.dart';
import '../domain/staff_auth.dart';

/// The signed-in user and their token claims, on every token change.
final signInProvider = StreamProvider<SignIn?>(
  (ref) => ref.watch(staffAuthProvider).signIns(),
);

/// Signed-in staff user and their access: the claim, else their staff
/// record, followed live (a removed record locks the dashboard at once).
final staffAccessProvider = StreamProvider<StaffAccess>((ref) async* {
  final signIn = await ref.watch(signInProvider.future);
  yield* staffAccessStream(
    signIn,
    ref.watch(staffRecordReaderProvider).watchRole,
  );
});
