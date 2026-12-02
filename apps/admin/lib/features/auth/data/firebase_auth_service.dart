import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_service.dart';

class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<SignIn?> signIns() => _auth.idTokenChanges().asyncMap((user) async {
    if (user == null) return null;
    final claims = (await user.getIdTokenResult()).claims ?? const {};
    return (
      uid: user.uid,
      email: user.email,
      roleClaim: claims['role'],
      // What the rules see (request.auth.token.email_verified).
      emailVerified: claims['email_verified'] == true,
    );
  });

  @override
  bool get isSignedIn => _auth.currentUser != null;

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendEmailVerification() => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _auth.setLanguageCode('ar');
    await user.sendEmailVerification();
  });

  @override
  Future<bool> refreshEmailVerified() => _guard(() async {
    await _auth.currentUser?.reload();
    final fresh = _auth.currentUser;
    if (fresh == null || !fresh.emailVerified) return false;
    await fresh.getIdToken(true);
    return true;
  });

  /// Runs [call], reporting Firebase auth errors as [AuthException].
  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on FirebaseAuthException catch (e) {
      throw AuthException(failureOf(e.code));
    }
  }

  static AuthFailure failureOf(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' => AuthFailure.invalidCredentials,
    'too-many-requests' => AuthFailure.tooManyRequests,
    _ => AuthFailure.other,
  };
}
