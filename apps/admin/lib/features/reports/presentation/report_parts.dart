import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../domain/sales_report.dart';

/// A headline number with its label.
class StatTile extends StatelessWidget {
  const StatTile(this.label, this.value, this.width, {super.key});

  final String label;
  final String value;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReportSection extends StatelessWidget {
  const ReportSection(this.title, {super.key, this.note, this.action});

  final String title;
  final String? note;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleLarge),
                if (note != null)
                  Text(
                    note!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Figures that line up in columns.
const tabularFigures = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

/// Rows of figures, as wide as the card (scrolling sideways on a phone).
class ReportTable extends StatelessWidget {
  const ReportTable({super.key, required this.columns, required this.rows});

  final List<String> columns;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: box.maxWidth),
            child: DataTable(
              columnSpacing: 24,
              horizontalMargin: 16,
              columns: [for (final c in columns) DataColumn(label: Text(c))],
              rows: [
                for (final r in rows)
                  DataRow(
                    cells: [
                      for (final v in r)
                        DataCell(
                          Text(
                            v,
                            maxLines: 1,
                            softWrap: false,
                            style: tabularFigures,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A ranking: name, a bar for how many (one colour) with the count at its
/// tip, and the revenue. On a phone the bar goes under the name.
class RankList extends StatelessWidget {
  const RankList(this.items, {super.key});

  final List<Ranked> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final most = items.fold(1, (m, r) => max(m, r.count));
    Widget bar(Ranked r) => LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          Container(
            width: max(2.0, (box.maxWidth - 56) * r.count / most),
            height: 12,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: const BorderRadiusDirectional.horizontal(
                end: Radius.circular(4),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(AppStrings.grouped(r.count), style: tabularFigures),
        ],
      ),
    );
    return Card(
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow = box.maxWidth < 560;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final (i, r) in items.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                r.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!narrow) Expanded(flex: 4, child: bar(r)),
                            SizedBox(
                              width: 110,
                              child: Text(
                                AppStrings.amount(r.revenue),
                                textAlign: TextAlign.end,
                                style: tabularFigures,
                              ),
                            ),
                          ],
                        ),
                        if (narrow)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 28,
                              top: 6,
                            ),
                            child: bar(r),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
