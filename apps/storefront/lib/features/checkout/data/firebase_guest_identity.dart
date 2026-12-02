import 'package:firebase_auth/firebase_auth.dart';

import '../domain/guest_identity.dart';

/// The guest as a Firebase Anonymous Auth user.
class FirebaseGuestIdentity implements GuestIdentity {
  const FirebaseGuestIdentity(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<String> uid() async {
    final user = _auth.currentUser ?? (await _auth.signInAnonymously()).user;
    return user!.uid;
  }
}
