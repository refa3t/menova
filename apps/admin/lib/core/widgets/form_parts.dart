import 'package:flutter/material.dart';

import '../strings/app_strings.dart';

/// A full page spinner, while what a page needs loads.
class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// A full page message (e.g. [AppStrings.loadError]).
class MessagePage extends StatelessWidget {
  const MessagePage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(message)));
}

/// What stops a form from saving: «fix these» and one line per issue.
class IssueList extends StatelessWidget {
  const IssueList(this.issues, {super.key});

  final List<String> issues;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: Theme.of(context).colorScheme.error);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.fixErrors, style: style),
        for (final i in issues) Text('• $i', style: style),
      ],
    );
  }
}

/// The save button at the bottom of an edit page; locked while saving.
class SaveBar extends StatelessWidget {
  const SaveBar({
    super.key,
    required this.saving,
    required this.onSave,
    this.label = AppStrings.save,
  });

  final bool saving;
  final VoidCallback onSave;
  final String label;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: FilledButton(
        onPressed: saving ? null : onSave,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        child: Text(saving ? AppStrings.saving : label),
      ),
    ),
  );
}

/// A text field for an amount of money in pounds (LTR, decimal keyboard).
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.error,
    this.errorMaxLines = 4,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? error;
  final int errorMaxLines;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    textDirection: TextDirection.ltr,
    decoration: InputDecoration(
      labelText: label,
      helperText: hint,
      errorText: error,
      errorMaxLines: errorMaxLines,
    ),
  );
}

/// The Arabic and English name fields of a record.
class NameFields extends StatelessWidget {
  const NameFields({super.key, required this.arabic, required this.english});

  final TextEditingController arabic;
  final TextEditingController english;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: arabic,
        decoration: const InputDecoration(labelText: AppStrings.nameAr),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: english,
        textDirection: TextDirection.ltr,
        decoration: const InputDecoration(labelText: AppStrings.nameEn),
      ),
    ],
  );
}

/// Runs [action], then shows [done] (if any), or [failed] when it throws.
/// Returns whether it succeeded.
Future<bool> runWithFeedback(
  ScaffoldMessengerState messenger,
  Future<void> Function() action, {
  String? done,
  String failed = AppStrings.saveFailed,
}) async {
  try {
    await action();
    if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    return true;
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(failed)));
    return false;
  }
}
