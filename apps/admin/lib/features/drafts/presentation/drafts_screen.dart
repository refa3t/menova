import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../../auth/data/auth_providers.dart';
import '../../catalog/data/catalog_providers.dart';
import '../data/drafts_providers.dart';
import '../domain/draft.dart';
import '../domain/draft_publishing.dart';

/// Pending drafts (P3-09): what each changes (live → draft), and publishing
/// them. Each publish is checked like a save, applied on top of the live
/// record and audited, and drops its draft in the same write.
class DraftsScreen extends ConsumerStatefulWidget {
  const DraftsScreen({super.key});

  @override
  ConsumerState<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends ConsumerState<DraftsScreen> {
  var _publishing = false;

  /// The live catalog, as loaded so far.
  CatalogSnapshot get _catalog => CatalogSnapshot(
    products: ref.read(productsProvider).value ?? const [],
    ingredients: ref.read(ingredientsProvider).value ?? const {},
    assets: ref.read(assetsProvider).value ?? const {},
    definitions: ref.read(definitionsProvider),
  );

  Future<void> _publish(List<Draft> drafts) async {
    final who = ref.read(grantedAdminProvider);
    if (who == null || _publishing) return;
    setState(() => _publishing = true);
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(draftPublisherProvider)
        .publish(who, drafts, _catalog);
    if (mounted) setState(() => _publishing = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          [
            AppStrings.published(result.published),
            if (result.failed.isNotEmpty)
              AppStrings.notPublished(result.failed.join('، ')),
          ].join('\n'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final drafts = ref.watch(draftsProvider);
    // Live records, to show what each draft changes.
    ref.watch(productsProvider);
    ref.watch(ingredientsProvider);
    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.drafts)),
      body: drafts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(AppStrings.loadError)),
        data: (list) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  AppStrings.draftsNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(AppStrings.noDrafts),
                  )
                else ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.icon(
                      onPressed: _publishing ? null : () => _publish(list),
                      icon: const Icon(Icons.publish),
                      label: Text(
                        _publishing
                            ? AppStrings.publishing
                            : AppStrings.publishAll(list.length),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final d in list)
                    _DraftCard(
                      draft: d,
                      live: liveRecordOf(d, _catalog),
                      publishing: _publishing,
                      onPublish: () => _publish([d]),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DraftCard extends ConsumerWidget {
  const _DraftCard({
    required this.draft,
    required this.live,
    required this.publishing,
    required this.onPublish,
  });

  final Draft draft;
  final Json? live;
  final bool publishing;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final after = draft.applyTo(live);
    final conflicts = draft.conflictsWith(live);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${AppStrings.draftKind(draft.kind.name)}: ${after['name'] ?? draft.recordId}'
              '${draft.isNew ? ' · ${AppStrings.newRecord}' : ''}',
              style: theme.textTheme.titleMedium,
            ),
            Text(
              '${draft.byEmail ?? draft.by ?? ''} · ${AppStrings.when(draft.at)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (!draft.isNew)
              for (final e in draft.changes.entries)
                Text(
                  '${AppStrings.field(e.key)}: '
                  '${AppStrings.fieldValue(e.key, live?[e.key])} ← '
                  '${AppStrings.fieldValue(e.key, e.value)}',
                ),
            if (conflicts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  AppStrings.changedSince(
                    conflicts.map(AppStrings.field).join('، '),
                  ),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: publishing ? null : onPublish,
                  child: const Text(AppStrings.publish),
                ),
                OutlinedButton(
                  // Each kind's edit page is /{collection}/{id}.
                  onPressed: () => context.push(
                    '/${draft.kind.collection}/${draft.recordId}',
                  ),
                  child: const Text(AppStrings.open),
                ),
                TextButton(
                  onPressed: () => ref.read(draftWriterProvider).discard(draft),
                  child: const Text(AppStrings.discardDraft),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
