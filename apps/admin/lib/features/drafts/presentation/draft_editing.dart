import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../auth/domain/admin_access.dart';
import '../data/drafts_providers.dart';
import '../domain/draft.dart';
import 'draft_note.dart';

/// Saves [edited] as the draft of [target] (P3-09) and leaves the edit
/// page, or reports a failure and stays.
Future<void> saveDraftAndClose(
  BuildContext context,
  WidgetRef ref, {
  required Granted who,
  required DraftKind kind,
  required String target,
  required Json? live,
  required Json edited,
}) async {
  try {
    await ref
        .read(draftWriterProvider)
        .save(who: who, kind: kind, target: target, live: live, edited: edited);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.draftSaved)));
    context.pop();
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.saveFailed)));
    }
  }
}

/// The pending draft of the record being edited, with a way to drop it
/// and leave the page.
class PendingDraftNote extends ConsumerWidget {
  const PendingDraftNote({super.key, required this.draft});

  final Draft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DraftNote(
      draft: draft,
      onDiscard: () async {
        await ref.read(draftWriterProvider).discard(draft);
        if (context.mounted) context.pop();
      },
    ),
  );
}
