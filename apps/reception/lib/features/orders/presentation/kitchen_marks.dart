import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// "بدون X" on the card: a bordered red block, so it cannot be mistaken for
/// an extra or a note.
class WithoutMark extends StatelessWidget {
  const WithoutMark(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: KitchenColors.withoutSoft,
        border: Border.all(color: KitchenColors.without, width: 2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: KitchenColors.without,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// An added extra: a bold green "+" line.
class ExtraLine extends StatelessWidget {
  const ExtraLine(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: KitchenColors.extra,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// A guest's note in a yellow box with a strong edge on the start side.
class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const BoxDecoration(
        color: KitchenColors.noteSoft,
        border: BorderDirectional(
          start: BorderSide(color: KitchenColors.noteEdge, width: 4),
        ),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
