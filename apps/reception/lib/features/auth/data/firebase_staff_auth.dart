import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../domain/staff_auth.dart';

/// [AuthError] for a Firebase Auth error [code].
AuthError authErrorOf(String code) => switch (code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' ||
  'invalid-email' => AuthError.invalidCredentials,
  'too-many-requests' => AuthError.tooManyRequests,
  _ => AuthError.failed,
};

/// Staff sign-in, identity and email verification on Firebase Auth.
class FirebaseStaffAuth
    implements StaffAuth, EmailVerification, StaffIdentity {
  const FirebaseStaffAuth(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<SignIn?> signIns() => _auth.idTokenChanges().asyncMap((user) async {
    if (user == null) return null;
    final claims = (await user.getIdTokenResult()).claims ?? const {};
    return (
      email: user.email,
      role: claims['role'],
      // What the rules see (request.auth.token.email_verified).
      emailVerified: claims['email_verified'] == true,
    );
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _mapped(
        () => _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        ),
      );

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  String get currentUid => _auth.currentUser!.uid;

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  bool get isSignedIn => _auth.currentUser != null;

  @override
  Future<void> sendVerification() => _mapped(() async {
    await _auth.setLanguageCode('ar');
    await _auth.currentUser!.sendEmailVerification();
  });

  @override
  Future<bool> refreshVerified() => _mapped(() async {
    await _auth.currentUser!.reload();
    final fresh = _auth.currentUser;
    if (fresh == null || !fresh.emailVerified) return false;
    await fresh.getIdToken(true);
    return true;
  });

  /// Runs [action], turning Firebase Auth errors into [AuthException].
  static Future<T> _mapped<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(authErrorOf(e.code));
    }
  }
}

final _firebaseStaffAuthProvider = Provider(
  (ref) => FirebaseStaffAuth(ref.watch(firebaseAuthProvider)),
);

final staffAuthProvider = Provider<StaffAuth>(
  (ref) => ref.watch(_firebaseStaffAuthProvider),
);

final emailVerificationProvider = Provider<EmailVerification>(
  (ref) => ref.watch(_firebaseStaffAuthProvider),
);

final staffIdentityProvider = Provider<StaffIdentity>(
  (ref) => ref.watch(_firebaseStaffAuthProvider),
);
