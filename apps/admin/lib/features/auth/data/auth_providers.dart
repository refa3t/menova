import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_providers.dart';
import '../../staff/data/staff_providers.dart';
import '../domain/access_stream.dart';
import '../domain/admin_access.dart';
import '../domain/auth_service.dart';
import 'firebase_auth_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => FirebaseAuthService(ref.watch(firebaseAuthProvider)),
);

/// The signed-in user and their token claims, on every token change.
final signInProvider = StreamProvider<SignIn?>(
  (ref) => ref.watch(authServiceProvider).signIns(),
);

/// Signed-in admin user and their access: the claim, else their staff
/// record, followed live (a removed record locks the panel at once).
final adminAccessProvider = StreamProvider<AdminAccess>((ref) async* {
  final signIn = await ref.watch(signInProvider.future);
  yield* watchAdminAccess(signIn, ref.watch(staffRoleLookupProvider));
});

/// The signed-in admin who may write, or null (not loaded, or not granted).
/// Every audited change is recorded under this user.
final grantedAdminProvider = Provider<Granted?>(
  (ref) => switch (ref.watch(adminAccessProvider).value) {
    final Granted g => g,
    _ => null,
  },
);
