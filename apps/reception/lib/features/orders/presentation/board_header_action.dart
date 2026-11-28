import 'package:flutter/material.dart';

/// A header button: icon with tooltip on a phone, icon and label otherwise.
class BoardHeaderAction extends StatelessWidget {
  const BoardHeaderAction({
    super.key,
    required this.narrow,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final bool narrow;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => narrow
      ? IconButton(tooltip: label, onPressed: onPressed, icon: Icon(icon))
      : TextButton.icon(
          onPressed: onPressed,
          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
          icon: Icon(icon),
          label: Text(label),
        );
}
