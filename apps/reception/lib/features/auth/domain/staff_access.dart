import 'dart:async';

import 'staff_auth.dart';

/// Roles allowed into the reception dashboard. A role comes from the custom
/// claim `role` (tools/bin/set_staff_role.dart) or from the owner's staff
/// record staff/{lowercased email} once the email is verified; Firestore
/// rules check the same (hasRole). The owner sees the orders too, but only
/// by claim: a staff record never grants owner.
const staffRoles = {'reception', 'kitchen', 'owner'};

/// Roles a staff record may grant here.
const recordStaffRoles = {'reception', 'kitchen'};

enum StaffAccess { signedOut, denied, needsVerification, granted }

/// The staff record id for [email], as the rules look it up.
String staffRecordId(String email) => email.trim().toLowerCase();

/// Access from the claim first, else from the staff record's role
/// ([staffRole], null when there is none) with a verified email.
StaffAccess staffAccessFor({
  required bool signedIn,
  Object? role,
  bool emailVerified = false,
  Object? staffRole,
}) {
  if (!signedIn) return StaffAccess.signedOut;
  if (staffRoles.contains(role)) return StaffAccess.granted;
  if (!recordStaffRoles.contains(staffRole)) return StaffAccess.denied;
  return emailVerified ? StaffAccess.granted : StaffAccess.needsVerification;
}

/// Access for [signIn]: the claim alone when it decides, else the staff
/// record's role followed live through [recordRole] (a removed record
/// locks the dashboard at once; a record that cannot be read denies).
Stream<StaffAccess> staffAccessStream(
  SignIn? signIn,
  Stream<Object?> Function(String recordId) recordRole,
) async* {
  if (signIn == null) {
    yield StaffAccess.signedOut;
    return;
  }
  StaffAccess accessWith(Object? staffRole) => staffAccessFor(
    signedIn: true,
    role: signIn.role,
    emailVerified: signIn.emailVerified,
    staffRole: staffRole,
  );
  final byClaim = accessWith(null);
  final email = signIn.email;
  if (byClaim == StaffAccess.granted || email == null || email.isEmpty) {
    yield byClaim;
    return;
  }
  yield* recordRole(staffRecordId(email))
      .map(accessWith)
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (_, _, sink) => sink.add(StaffAccess.denied),
        ),
      );
}
