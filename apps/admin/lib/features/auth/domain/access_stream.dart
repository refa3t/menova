import 'dart:async';

import '../../staff/domain/staff_repository.dart';
import 'admin_access.dart';
import 'auth_service.dart';

/// The access of [signIn]: from the claim when it grants a role, else from
/// the staff record of the email, followed live through [staff] (a removed
/// record locks the panel at once; a record that cannot be read denies).
Stream<AdminAccess> watchAdminAccess(
  SignIn? signIn,
  StaffRoleLookup staff,
) async* {
  if (signIn == null) {
    yield const SignedOut();
    return;
  }
  AdminAccess accessWith(Object? staffRole) => adminAccessFor(
    uid: signIn.uid,
    email: signIn.email,
    roleClaim: signIn.roleClaim,
    emailVerified: signIn.emailVerified,
    staffRole: staffRole,
  );
  final byClaim = accessWith(null);
  final email = signIn.email;
  if (byClaim is Granted || email == null || email.isEmpty) {
    yield byClaim;
    return;
  }
  yield* staff
      .watchRole(email)
      .map(accessWith)
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (_, _, sink) => sink.add(const Denied()),
        ),
      );
}
