import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:product_builder/product_builder.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/top_bar.dart';
import '../../menu/domain/menu.dart';
import '../../menu/presentation/menu_providers.dart';
import '../domain/add_to_cart.dart';
import 'animation/add_animation.dart';
import 'builder_dependencies.dart';
import 'builder_providers.dart';
import 'price_providers.dart';
import 'widgets/add_bar.dart';
import 'widgets/builder_body.dart';

export 'animation/product_capture.dart' show liteCaptureRatio;
export 'builder_assets.dart' show animationImages;

/// The orchestrator screen: wires the builder, pricing and animation
/// engines to the UI and the cart, with no category logic (ARC-03). It is
/// the only place that connects them: the body draws the builder, the
/// commit writes the cart, and the animation only shows what was built.
class BuilderScreen extends ConsumerStatefulWidget {
  const BuilderScreen({super.key, required this.productId, this.lineId});

  final String productId;

  /// Cart line being edited, if any (AC-18).
  final String? lineId;

  @override
  ConsumerState<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends ConsumerState<BuilderScreen> {
  /// How long the button shows the item as added.
  static const _doneFor = Duration(milliseconds: 1200);

  /// The canvas and its pieces' layer. New ones when this page shows
  /// another product or line: the canvas must then start afresh.
  var _canvasKey = GlobalKey();
  var _piecesKey = GlobalKey();
  final _cartKey = GlobalKey();
  final _animation = AddAnimation();
  AddStatus _status = AddStatus.idle;

  BuilderKey get _key => (productId: widget.productId, lineId: widget.lineId);

  bool _exists(Menu menu) => menu.categories.any(
    (c) => c.products.any((p) => p.id == widget.productId),
  );

  @override
  void initState() {
    super.initState();
    if (widget.lineId == null) {
      ref.read(analyticsProvider).event('view_item', {
        'item_id': widget.productId,
      });
    }
  }

  @override
  void didUpdateWidget(BuilderScreen old) {
    super.didUpdateWidget(old);
    // The router may reuse this page for another product's address.
    if (old.productId != widget.productId || old.lineId != widget.lineId) {
      _canvasKey = GlobalKey();
      _piecesKey = GlobalKey();
    }
  }

  @override
  void dispose() {
    // Leaving mid-animation cancels it; the cart item is already committed.
    _animation.dispose();
    super.dispose();
  }

  /// Adds the item (or updates the edited line) in one atomic step BEFORE
  /// any animation (ARC-07). The button stays locked while the sequence
  /// runs, so repeated taps add a single item (AC-16).
  void _commit() {
    if (_status != AddStatus.idle) return;
    final state = ref.read(builderProvider(_key));
    final result = ref
        .read(addToCartProvider)
        .commit(
          state.selection,
          lineId: widget.lineId,
          total: ref.read(priceProvider(_key))?.total,
        );
    if (result == CommitResult.lineUpdated) {
      context.pop();
      return;
    }
    setState(() => _status = AddStatus.busy);
    if (!_playAnimation(state)) _finish();
  }

  /// Runs the category's add-to-cart sequence over the screen; false when
  /// nothing plays.
  bool _playAnimation(BuilderState state) {
    final menu = ref.read(menuProvider).value;
    if (menu == null) return false;
    return _animation.play(
      context,
      state: state,
      menu: menu,
      canvasKey: _canvasKey,
      piecesKey: _piecesKey,
      cartKey: _cartKey,
      isPhone: ref.read(deviceProfileProvider).isPhone,
      onCompleted: _finish,
    );
  }

  void _finish() {
    if (!mounted) return;
    setState(() => _status = AddStatus.done);
    Future<void>.delayed(_doneFor, () {
      if (mounted) setState(() => _status = AddStatus.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final menu = ref.watch(menuProvider);
    return Scaffold(
      drawer: const AppDrawer(active: NavItem.menu),
      appBar: TopBar(active: NavItem.menu, cartKey: _cartKey),
      bottomNavigationBar: menu.hasValue && _exists(menu.requireValue)
          ? Consumer(
              builder: (context, ref, _) => AddBar(
                total: ref.watch(priceProvider(_key))?.total,
                label: widget.lineId == null
                    ? AppStrings.addToCart
                    : AppStrings.update,
                status: _status,
                onAdd: _commit,
              ),
            )
          : null,
      body: menu.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(AppStrings.menuLoadError)),
        data: (menu) {
          if (!_exists(menu)) {
            return Center(child: Text(AppStrings.productNotFound));
          }
          return BuilderBody(
            menu: menu,
            builderKey: _key,
            canvasKey: _canvasKey,
            piecesKey: _piecesKey,
            productHidden: _status == AddStatus.busy,
          );
        },
      ),
    );
  }
}
