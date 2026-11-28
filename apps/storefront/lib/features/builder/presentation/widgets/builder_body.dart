import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:product_builder/product_builder.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feature_strip.dart';
import '../../../menu/domain/menu.dart';
import '../builder_assets.dart';
import '../builder_ingredients.dart';
import '../builder_providers.dart';
import '../price_providers.dart';
import 'product_canvas_panel.dart';
import 'product_details.dart';

/// The open product's page: the canvas beside (or above) its details.
/// Precaches what the builder may draw when the product opens.
class BuilderBody extends ConsumerStatefulWidget {
  const BuilderBody({
    super.key,
    required this.menu,
    required this.builderKey,
    required this.canvasKey,
    required this.piecesKey,
    this.productHidden = false,
  });

  final Menu menu;
  final BuilderKey builderKey;

  /// While the add sequence runs, the product has left the page (it is in
  /// the oven, on the griddle, flying to the cart); its place stays.
  final bool productHidden;

  /// Marks the canvas so the orchestrator can start the animation from it,
  /// and its pieces' own layer.
  final GlobalKey canvasKey;
  final GlobalKey piecesKey;

  @override
  ConsumerState<BuilderBody> createState() => _BuilderBodyState();
}

class _BuilderBodyState extends ConsumerState<BuilderBody> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final def = ref.read(builderProvider(widget.builderKey)).definition;
    precacheBuilderAssets(context, def, widget.menu);
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    final state = ref.watch(builderProvider(widget.builderKey));
    final controller = ref.read(builderProvider(widget.builderKey).notifier);
    final def = state.definition;
    final strategy = placementStrategies[def.placement.strategy];
    final base = menu.assets[state.activeBase.rawAssetId];
    if (strategy == null || base == null) {
      return Center(child: Text(AppStrings.productNotFound));
    }
    final ingredients = BuilderIngredients(state, menu);
    final canvas = ProductCanvasPanel(
      state: state,
      ingredients: ingredients,
      strategy: strategy,
      baseImageUrl: base.secureUrl,
      canvasKey: widget.canvasKey,
      piecesKey: widget.piecesKey,
      productHidden: widget.productHidden,
    );
    final details = ProductDetails(
      state: state,
      controller: controller,
      ingredients: ingredients,
      price: ref.watch(priceProvider(widget.builderKey)),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final gutter = AppLayout.gutter(box.maxWidth);
        final wide = box.maxWidth >= 900;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppLayout.maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BackToMenu(categoryId: def.id),
                  const SizedBox(height: 12),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 11,
                          child: Column(
                            children: [
                              canvas,
                              const SizedBox(height: 24),
                              const FeatureStrip(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 48),
                        Expanded(flex: 9, child: details),
                      ],
                    )
                  else ...[
                    canvas,
                    const SizedBox(height: 20),
                    details,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Back to where the guest came from, or to the product's category.
class _BackToMenu extends StatelessWidget {
  const _BackToMenu({required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go('/category/$categoryId'),
      icon: const BackButtonIcon(),
      label: Text(AppStrings.backToMenu),
      style: TextButton.styleFrom(foregroundColor: AppColors.text),
    ),
  );
}
