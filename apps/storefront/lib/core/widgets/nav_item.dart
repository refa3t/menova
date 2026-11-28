import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../strings/app_strings.dart';

/// The site's header links, shared by the top bar and the drawer: a new
/// link is added here once.
enum NavItem {
  home(Icons.home_outlined),
  menu(Icons.restaurant_menu),
  about(Icons.info_outline),
  contact(Icons.call_outlined);

  const NavItem(this.icon);

  /// The drawer's icon.
  final IconData icon;

  String get label => switch (this) {
    NavItem.home => AppStrings.navHome,
    NavItem.menu => AppStrings.navMenu,
    NavItem.about => AppStrings.navAbout,
    NavItem.contact => AppStrings.navContact,
  };

  /// Follows the link. [onMenuTap] scrolls to the menu on the home page;
  /// without it the menu link goes home.
  void open(BuildContext context, {VoidCallback? onMenuTap}) => switch (this) {
    NavItem.home => context.go('/'),
    NavItem.menu => onMenuTap != null ? onMenuTap() : context.go('/'),
    NavItem.about || NavItem.contact => context.push('/about'),
  };
}
