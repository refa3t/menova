/// The signed-in user and their token claims, on every token change (so a
/// newly granted claim or a verified email applies after a refresh).
typedef SignIn = ({
  String uid,
  String? email,
  Object? roleClaim,
  bool emailVerified,
});

/// Why an auth call failed, as the screens report it.
enum AuthFailure { invalidCredentials, tooManyRequests, other }

class AuthException implements Exception {
  const AuthException(this.failure);
  final AuthFailure failure;

  @override
  String toString() => 'AuthException(${failure.name})';
}

/// Signing staff in and out, and verifying their email (P3-01). Failures of
/// the auth service itself are thrown as [AuthException].
abstract interface class AuthService {
  /// The current sign-in on every token change; null when signed out.
  Stream<SignIn?> signIns();

  bool get isSignedIn;

  Future<void> signInWithEmail({
    required String email,
    required String password,
  });

  Future<void> signOut();

  /// Sends the verification email (in Arabic) to the signed-in user.
  Future<void> sendEmailVerification();

  /// Reloads the signed-in user; when the email is now verified, refreshes
  /// the token (the rules read email_verified from it) and returns true.
  Future<bool> refreshEmailVerified();
}
