import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import 'menu_widgets.dart';

/// The home page's hero: the offer line, "Order now" and a featured
/// product on its board.
class MenuHero extends StatelessWidget {
  const MenuHero({super.key, required this.featured, required this.onOrder});

  final Widget? featured;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= AppLayout.tablet;
    final gutter = AppLayout.gutter(width);
    final titleStyle = TextStyle(
      fontSize: wide ? 52 : 34,
      fontWeight: FontWeight.w800,
      height: 1.1,
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppStrings.heroEyebrow,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        Text(AppStrings.heroTitle1, style: titleStyle),
        Text(
          AppStrings.heroTitle2,
          style: titleStyle.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: 12),
        Text(
          AppStrings.heroSubtitle,
          style: const TextStyle(fontSize: 17, color: AppColors.textMuted),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: onOrder,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          ),
          icon: const Icon(Icons.arrow_forward),
          iconAlignment: IconAlignment.end,
          label: Text(
            AppStrings.orderNow,
            style: const TextStyle(fontSize: 17),
          ),
        ),
      ],
    );
    final image = featured == null
        ? const SizedBox.shrink()
        : PreviewBoard(child: featured!);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFBF1EA), Color(0xFFF4E2D6)],
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: gutter, vertical: 32),
      child: wide
          ? Row(
              children: [
                Expanded(child: text),
                SizedBox(width: 340, child: image),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: SizedBox(width: 240, child: image)),
                const SizedBox(height: 20),
                text,
              ],
            ),
    );
  }
}
