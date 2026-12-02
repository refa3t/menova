import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/clock.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/form_parts.dart';
import '../../audit/data/audit_providers.dart';
import '../../audit/domain/audited_change.dart';
import '../../audit/domain/audited_writer.dart';
import '../../auth/data/auth_providers.dart';
import '../data/catalog_providers.dart';
import '../domain/availability_changes.dart';

/// When a record stopped now «لنهاية اليوم» comes back (epoch
/// milliseconds): the next end of the business day the owner set in
/// `settings/store` (the interim default if unset or unreadable), in the
/// device's local time.
Future<int> stopForDayUntil(WidgetRef ref) async {
  var hour = defaultDayEndHour;
  // Listened while read: a provider nobody listens to is paused.
  final sub = ref.listenManual(storeSettingsProvider, (_, _) {});
  try {
    hour = (await ref.read(storeSettingsProvider.future))?.dayEndHour ?? hour;
  } on Object {
    // Keep the default: stopping must still work.
  } finally {
    sub.close();
  }
  return dayEndUntil(ref.read(clockProvider)(), hour);
}

/// Saves one row's availability [change] (audited), reporting a failure.
/// Nothing happens when [change] is null (already in that state).
Future<void> saveAvailabilityChange({
  required BuildContext context,
  required WidgetRef ref,
  required AuditedChange? change,
  String? doneMessage,
}) async {
  final who = ref.read(grantedAdminProvider);
  if (who == null || change == null) return;
  await runWithFeedback(
    ScaffoldMessenger.of(context),
    () => ref.read(auditedWriterProvider).apply(who, change),
    done: doneMessage,
  );
}

/// Asks to confirm, then saves [changes] (each audited in its batch) and
/// reports the result. [onProgress] follows the save; returns true when
/// every change was saved. [confirmText] replaces the stop/start question.
Future<bool> runBulkAvailability({
  required BuildContext context,
  required WidgetRef ref,
  required bool value,
  required List<AuditedChange> changes,
  required void Function(int done, int total) onProgress,
  String? confirmText,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  if (changes.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text(AppStrings.bulkNothing)),
    );
    return true;
  }
  final who = ref.read(grantedAdminProvider);
  if (who == null) return false;
  final ok = await _confirm(
    context,
    confirmText ??
        (value
            ? AppStrings.confirmStart(changes.length)
            : AppStrings.confirmStop(changes.length)),
  );
  if (ok != true) return false;
  onProgress(0, changes.length);
  final failed = await ref
      .read(auditedWriterProvider)
      .writeAll(who: who, changes: changes, onProgress: onProgress);
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        failed.isEmpty
            ? AppStrings.bulkDone(changes.length)
            : AppStrings.bulkPartial(
                changes.length - failed.length,
                failed.length,
              ),
      ),
    ),
  );
  return failed.isEmpty;
}

Future<bool?> _confirm(BuildContext context, String question) =>
    showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text(AppStrings.confirm),
          ),
        ],
      ),
    );

/// The selection and availability actions of a products or ingredients
/// list (P3-05): one row's switch or «stop for the day», and stopping or
/// starting the selected rows at once. Each save is audited.
mixin CatalogSelectionState<W extends ConsumerStatefulWidget, T>
    on ConsumerState<W> {
  /// The kind of record listed.
  ListedRecords<T> get records;

  /// Ids of the selected rows, in the order they were selected.
  final selected = <String>{};

  /// (done, total) while a bulk save runs.
  (int, int)? progress;

  bool get busy => progress != null;

  void select(String id, {required bool on}) =>
      setState(() => on ? selected.add(id) : selected.remove(id));

  void selectAll(Iterable<T> shown) =>
      setState(() => selected.addAll(shown.map(records.idOf)));

  void clearSelection() => setState(selected.clear);

  /// The list's time, refreshed when the next record stopped until a time
  /// comes back.
  DateTime watchNow(Iterable<T> all) => ref.watch(
    availabilityNowProvider(
      earliestPendingUntil(
        all.map(records.unavailableUntil),
        ref.read(clockProvider)(),
      ),
    ),
  );

  /// Start clears a stop until a time; stop lasts until started again.
  Future<void> setAvailable(T record, bool value) => saveAvailabilityChange(
    context: context,
    ref: ref,
    change: records.availabilityChanges([record], value).firstOrNull,
  );

  /// «إيقاف لنهاية اليوم»: back by itself at the end of the business day.
  Future<void> stopForDay(T record) async {
    final until = await stopForDayUntil(ref);
    if (!mounted) return;
    await saveAvailabilityChange(
      context: context,
      ref: ref,
      change: records.stopUntilChanges([record], until).firstOrNull,
      doneMessage: AppStrings.stoppedForDay(
        DateTime.fromMillisecondsSinceEpoch(until),
      ),
    );
  }

  /// Stops or starts [chosen] (the selected records), or stops them for the
  /// day ([forDay]); the selection clears when every save succeeded.
  Future<void> setSelected(
    List<T> chosen,
    bool value, {
    bool forDay = false,
  }) async {
    final until = forDay ? await stopForDayUntil(ref) : null;
    if (!mounted) return;
    final changes = until == null
        ? records.availabilityChanges(chosen, value)
        : records.stopUntilChanges(chosen, until);
    final done = await runBulkAvailability(
      context: context,
      ref: ref,
      value: value,
      changes: changes,
      confirmText: until == null
          ? null
          : AppStrings.confirmStopForDay(
              changes.length,
              DateTime.fromMillisecondsSinceEpoch(until),
            ),
      onProgress: (d, t) {
        if (mounted) setState(() => progress = (d, t));
      },
    );
    if (mounted) {
      setState(() {
        progress = null;
        if (done) selected.clear();
      });
    }
  }
}
