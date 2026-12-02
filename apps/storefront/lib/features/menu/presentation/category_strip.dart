import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/menu.dart';
import 'product_card.dart';

/// A category on the home page (owner request): its name, which opens the
/// category's full menu, and a horizontal strip of its first products.
class CategoryStrip extends StatefulWidget {
  const CategoryStrip({
    super.key,
    required this.menu,
    required this.category,
    required this.gutter,
  });

  /// How many products the home strip shows before "View All".
  static const _shown = 10;

  final Menu menu;
  final MenuCategory category;
  final double gutter;

  @override
  State<CategoryStrip> createState() => CategoryStripState();
}

class CategoryStripState extends State<CategoryStrip> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    final category = widget.category;
    final gutter = widget.gutter;
    final def = category.definition;
    void open() => context.push('/category/${def.id}');
    final products = category.products.take(CategoryStrip._shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 12),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: open,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.localized(def.name, def.names),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          AppStrings.productCount(category.products.length),
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: open,
                icon: const Icon(Icons.arrow_forward, size: 18),
                iconAlignment: IconAlignment.end,
                label: Text(AppStrings.viewAll),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 312,
          // Mouse users can drag the strip too (Flutter drags only touch by
          // default); the scrollbar shows there is more.
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
            child: Scrollbar(
              controller: _controller,
              child: ListView.separated(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: gutter),
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    width: 190,
                    child: ProductCard(
                      menu: menu,
                      category: category,
                      product: products[i],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
