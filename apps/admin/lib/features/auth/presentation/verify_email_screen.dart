import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../data/auth_providers.dart';
import '../domain/auth_service.dart';

/// Shown to a signed-in user whose email has a staff record but is not
/// verified yet: the record grants nothing until it is (P3-01).
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, this.email});

  final String? email;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _busy = false;
  String? _message;

  AuthService get _auth => ref.read(authServiceProvider);

  /// Runs [action] (its result is the message to show), reporting a
  /// failure. Nothing happens when signed out or busy.
  Future<void> _run(Future<String?> Function() action) async {
    if (!_auth.isSignedIn || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      message = await action();
    } on AuthException catch (e) {
      message = e.failure == AuthFailure.tooManyRequests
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

  Future<String?> _send() async {
    await _auth.sendEmailVerification();
    return AppStrings.verifySent;
  }

  /// Access is re-evaluated on the refreshed token.
  Future<String?> _check() async =>
      await _auth.refreshEmailVerified() ? null : AppStrings.notVerifiedYet;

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
              Text(AppStrings.verifyBody(widget.email)),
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
                onPressed: () => _auth.signOut(),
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
