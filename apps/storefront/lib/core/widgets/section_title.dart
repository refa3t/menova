import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A form or page section heading: primary icon and bold title.
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: AppText.sectionTitle)),
        ],
      ),
    );
  }
}
