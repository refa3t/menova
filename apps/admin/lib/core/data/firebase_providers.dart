import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Firebase services the data layer is built on. Only the Firestore and
/// Auth implementations in `data/` read these; everything else depends on
/// the repository interfaces. Read lazily, so a test that overrides the
/// repositories never touches Firebase.
final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);
