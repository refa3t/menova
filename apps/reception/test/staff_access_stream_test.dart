import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reception/core/strings/app_strings.dart';
import 'package:reception/features/auth/data/firebase_staff_auth.dart';
import 'package:reception/features/auth/domain/staff_access.dart';
import 'package:reception/features/auth/domain/staff_auth.dart';
import 'package:reception/features/auth/presentation/login_screen.dart';

SignIn user({String? email = 'Rec@X.com', Object? role, bool verified = true}) =>
    (email: email, role: role, emailVerified: verified);

void main() {
  group('staffAccessStream', () {
    Stream<Object?> noRecord(String id) =>
        throw StateError('record read for $id');

    test('signed out, or granted by claim, without reading a record', () {
      expect(staffAccessStream(null, noRecord), emits(StaffAccess.signedOut));
      expect(
        staffAccessStream(user(role: 'kitchen'), noRecord),
        emitsInOrder([StaffAccess.granted, emitsDone]),
      );
    });

    test('no email means no record to look up', () {
      expect(
        staffAccessStream(user(email: null), noRecord),
        emitsInOrder([StaffAccess.denied, emitsDone]),
      );
    });

    test('follows the record live, keyed by the lower-cased email', () async {
      final roles = StreamController<Object?>();
      final ids = <String>[];
      final access = staffAccessStream(user(), (id) {
        ids.add(id);
        return roles.stream;
      });
      roles
        ..add('reception')
        ..add(null) // record removed
        ..addError(StateError('TEMP permission denied'));
      await expectLater(
        access,
        emitsInOrder([
          StaffAccess.granted,
          StaffAccess.denied,
          StaffAccess.denied,
        ]),
      );
      expect(ids, ['rec@x.com']);
    });

    test('an unverified email with a record asks for verification', () {
      expect(
        staffAccessStream(
          user(verified: false),
          (_) => Stream.value('reception'),
        ),
        emits(StaffAccess.needsVerification),
      );
    });
  });

  test('Firebase error codes map to sign-in messages', () {
    for (final code in [
      'invalid-credential',
      'wrong-password',
      'user-not-found',
      'invalid-email',
    ]) {
      expect(loginErrorText(authErrorOf(code)), AppStrings.loginInvalid);
    }
    expect(
      loginErrorText(authErrorOf('too-many-requests')),
      AppStrings.loginTooMany,
    );
    expect(
      loginErrorText(authErrorOf('network-request-failed')),
      AppStrings.loginFailed,
    );
  });
}
