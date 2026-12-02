import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import 'nav_item.dart';

/// Navigation for narrow screens (HOME_SCREEN.md 2.2): the header links in
/// a side drawer.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, this.active, this.onMenuTap});

  final NavItem? active;
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    void go(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    Widget item(NavItem i) => ListTile(
      leading: Icon(i.icon, color: i == active ? AppColors.primary : null),
      title: Text(
        i.label,
        style: TextStyle(
          fontWeight: i == active ? FontWeight.w700 : FontWeight.w500,
          color: i == active ? AppColors.primary : AppColors.text,
        ),
      ),
      minTileHeight: 52,
      onTap: () => go(() => i.open(context, onMenuTap: onMenuTap)),
    );

    return Drawer(
      backgroundColor: AppColors.page,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            ListTile(
              leading: const Icon(Icons.local_pizza, color: AppColors.primary),
              title: Text(
                AppStrings.appTitle,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Divider(),
            for (final i in NavItem.values) item(i),
            ListTile(
              leading: const Icon(Icons.shopping_bag_outlined),
              title: Text(AppStrings.cart),
              minTileHeight: 52,
              onTap: () => go(() => context.push('/cart')),
            ),
          ],
        ),
      ),
    );
  }
}
