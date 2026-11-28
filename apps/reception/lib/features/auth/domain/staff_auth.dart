/// The signed-in user and their token claims.
typedef SignIn = ({String? email, Object? role, bool emailVerified});

/// Why signing in or verifying failed, independent of the auth provider.
enum AuthError { invalidCredentials, tooManyRequests, failed }

class AuthException implements Exception {
  const AuthException(this.error);

  final AuthError error;

  @override
  String toString() => 'AuthException(${error.name})';
}

/// Signing staff in and out.
abstract interface class StaffAuth {
  /// The user and their claims on every token change (so a newly granted
  /// claim or a verified email applies after a refresh); null signed out.
  Stream<SignIn?> signIns();

  /// Throws [AuthException] when the credentials are refused.
  Future<void> signIn({required String email, required String password});

  Future<void> signOut();
}

/// Verifying the email of a user whose staff record waits for it (P3-01).
abstract interface class EmailVerification {
  /// The signed-in user's email, null when signed out or without one.
  String? get currentEmail;

  bool get isSignedIn;

  /// Sends the verification message (in Arabic); throws [AuthException].
  Future<void> sendVerification();

  /// Reloads the user; when the email is now verified, refreshes the token
  /// (the rules read `email_verified` from it) and returns true. Throws
  /// [AuthException].
  Future<bool> refreshVerified();
}

/// The signed-in staff member, recorded as the author of each change.
abstract interface class StaffIdentity {
  /// The current user's uid; only called while signed in.
  String get currentUid;
}

/// The role on a staff record (`staff/{record id}`), live; null when there
/// is none.
abstract interface class StaffRecordReader {
  Stream<Object?> watchRole(String recordId);
}
