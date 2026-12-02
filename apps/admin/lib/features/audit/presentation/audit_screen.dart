import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../data/audit_providers.dart';

class AuditScreen extends ConsumerWidget {
  const AuditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(auditProvider);
    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.auditLog)),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(AppStrings.loadError)),
        data: (list) => list.isEmpty
            ? const Center(child: Text(AppStrings.auditEmpty))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final e in list)
                    Card(
                      child: ExpansionTile(
                        title: Text(
                          '${AppStrings.action(e.action)} · '
                          '${(e.after['name'] as String?) ?? e.target}',
                        ),
                        subtitle: Text(
                          '${e.byEmail ?? e.by} · ${AppStrings.when(e.at)}',
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          12,
                        ),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.target,
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          for (final c in e.changes.entries)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${c.key}: ${c.value.$1 ?? '—'} ← ${c.value.$2}',
                                textDirection: TextDirection.ltr,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
