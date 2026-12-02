import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/credit_footer.dart';
import '../../../core/widgets/feature_strip.dart';
import '../../../core/widgets/top_bar.dart';
import '../../cart/presentation/cart_fab.dart';
import '../domain/menu.dart';
import 'category_strip.dart';
import 'menu_hero.dart';
import 'menu_images.dart';
import 'menu_providers.dart';
import 'menu_widgets.dart';
import 'product_preview.dart';

/// Home page (reference design): header, hero, the menu's categories, the
/// features and the footer. A category opens its own page with its groups
/// and products (owner request). Generic over categories.
class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key});

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  final _categoriesKey = GlobalKey();
  Menu? _precached;

  void _scrollToCategories() {
    final ctx = _categoriesKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final menu = ref.watch(menuProvider);
    return Scaffold(
      drawer: AppDrawer(active: NavItem.home, onMenuTap: _scrollToCategories),
      floatingActionButton: menu.hasValue
          ? CartFab(menu: menu.requireValue)
          : null,
      appBar: TopBar(active: NavItem.home, onMenuTap: _scrollToCategories),
      body: menu.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            MenuErrorView(onRetry: () => reloadMenu(ref.invalidate)),
        data: (menu) {
          if (!identical(_precached, menu)) {
            _precached = menu;
            precacheMenuImages(context, menu);
          }
          if (menu.categories.isEmpty) {
            return Center(child: Text(AppStrings.menuEmpty));
          }
          return _body(context, menu);
        },
      ),
    );
  }

  Widget _body(BuildContext context, Menu menu) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = AppLayout.gutter(width);
    final first = menu.categories.first;
    final featured = first.products.firstOrNull;

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppLayout.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MenuHero(
                featured: featured == null
                    ? null
                    : ProductPreview(
                        menu: menu,
                        definition: first.definition,
                        product: featured,
                      ),
                // One category: go straight to it; several: show them.
                onOrder: menu.categories.length == 1
                    ? () => context.push('/category/${first.definition.id}')
                    : _scrollToCategories,
              ),
              SizedBox(key: _categoriesKey, height: 16),
              for (final c in menu.categories)
                CategoryStrip(menu: menu, category: c, gutter: gutter),
              Padding(
                padding: EdgeInsets.fromLTRB(gutter, 40, gutter, 24),
                child: const FeatureStrip(),
              ),
              const CreditFooter(),
            ],
          ),
        ),
      ),
    );
  }
}
