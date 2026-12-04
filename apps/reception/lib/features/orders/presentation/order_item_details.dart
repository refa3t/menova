import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import 'dashed_rule.dart';
import 'kitchen_marks.dart';
import 'order_labels.dart';

/// One item in full (FR-OR-03, P0-08): the quantity and name in bold, size
/// and options, kept defaults small and muted, extras as bold green "+"
/// lines, removed defaults as red "بدون X" blocks and the note in a yellow
/// box.
class OrderItemDetails extends StatelessWidget {
  const OrderItemDetails({super.key, required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    return _ItemFrame(
      children: [
        _ItemTitle(item.title),
        if (item.choices.isNotEmpty) Text(item.choices),
        if (item.kept.isNotEmpty)
          Text(
            '${AppStrings.includes}: '
            '${item.kept.keys.map(item.ingredientName).join('، ')}',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        for (final e in item.extras.entries)
          ExtraLine(item.extraLabel(e.key, e.value)),
        if (item.removed.isNotEmpty) _WithoutMarks(item),
        if (item.notesLabel case final notes?) NoteBox(notes),
      ],
    );
  }
}

/// One item in the compact card: the title, the extras on one line and the
/// "بدون X" blocks, which the kitchen must see without opening the card.
class OrderItemSummary extends StatelessWidget {
  const OrderItemSummary({super.key, required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    return _ItemFrame(
      children: [
        _ItemTitle(item.title),
        if (item.extrasLine.isNotEmpty) ExtraLine(item.extrasLine),
        if (item.removed.isNotEmpty) _WithoutMarks(item),
      ],
    );
  }
}

/// A dashed rule above the item, then its lines.
class _ItemFrame extends StatelessWidget {
  const _ItemFrame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DashedRule(color: AppColors.border),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _ItemTitle extends StatelessWidget {
  const _ItemTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
  );
}

class _WithoutMarks extends StatelessWidget {
  const _WithoutMarks(this.item);

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final id in item.removed) WithoutMark(item.withoutLabel(id)),
        ],
      ),
    );
  }
}
