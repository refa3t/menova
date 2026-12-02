import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../../../core/widgets/form_parts.dart';
import '../../audit/data/audit_providers.dart';
import '../../audit/domain/audited_change.dart';
import '../../audit/domain/audited_writer.dart';
import '../../auth/data/auth_providers.dart';
import '../data/catalog_providers.dart';
import '../domain/category_content_changes.dart';

/// Show/hide and order the developer's categories on the home page (P3-05).
/// Only categories that have a definition appear; none can be created here.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  /// Saves [changes] one by one (each audited), reporting a failure.
  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    List<AuditedChange> changes,
  ) async {
    final who = ref.read(grantedAdminProvider);
    if (who == null) return;
    final writer = ref.read(auditedWriterProvider);
    await runWithFeedback(ScaffoldMessenger.of(context), () async {
      for (final c in changes) {
        await writer.apply(who, c);
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final defs = ref.watch(definitionsProvider);
    final contents = ref.watch(categoryContentProvider);
    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.categories)),
      body: contents.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(AppStrings.loadError)),
        data: (all) {
          final list = definedCategories(all, defs.keys.toSet());
          void move(int i, int j) =>
              _save(context, ref, categorySwapChanges(list, i, j));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(AppStrings.categoriesNote),
              const SizedBox(height: 12),
              for (final (i, c) in list.indexed)
                Card(
                  child: ListTile(
                    minTileHeight: 64,
                    title: Text(
                      defs[c.categoryId]!.names['ar'] ??
                          defs[c.categoryId]!.name,
                    ),
                    subtitle: Text(
                      c.isVisible
                          ? AppStrings.visibleOnSite
                          : AppStrings.hiddenOnSite,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: AppStrings.moveUp,
                          onPressed: i == 0 ? null : () => move(i, i - 1),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          tooltip: AppStrings.moveDown,
                          onPressed: i == list.length - 1
                              ? null
                              : () => move(i, i + 1),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                        Switch(
                          value: c.isVisible,
                          onChanged: (v) => _save(context, ref, [
                            categoryVisibilityChange(c, v),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
