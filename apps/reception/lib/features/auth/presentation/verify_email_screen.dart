import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../data/firebase_staff_auth.dart';
import '../domain/staff_auth.dart';

/// Shown to a signed-in user whose email has a staff record but is not
/// verified yet: the record grants nothing until it is (P3-01).
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _busy = false;
  String? _message;

  EmailVerification get _verification => ref.read(emailVerificationProvider);

  Future<void> _run(Future<String?> Function(EmailVerification v) action) async {
    final verification = _verification;
    if (!verification.isSignedIn || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      message = await action(verification);
    } on AuthException catch (e) {
      message = e.error == AuthError.tooManyRequests
          ? AppStrings.loginTooMany
          : AppStrings.verifyFailed;
    } on Object {
      message = AppStrings.verifyFailed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  static Future<String?> _send(EmailVerification v) async {
    await v.sendVerification();
    return AppStrings.verifySent;
  }

  /// Access is re-evaluated on the refreshed token once verified.
  static Future<String?> _check(EmailVerification v) async =>
      await v.refreshVerified() ? null : AppStrings.notVerifiedYet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                AppStrings.verifyTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.verifyBody(_verification.currentEmail),
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(_message!, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : () => _run(_send),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text(AppStrings.sendVerification),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _busy ? null : () => _run(_check),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text(AppStrings.checkAgain),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: ref.read(staffAuthProvider).signOut,
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                child: const Text(AppStrings.signOut),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
