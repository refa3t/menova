import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/time/clock.dart';
import '../../auth/data/firebase_staff_auth.dart';
import '../data/new_order_sound.dart';
import '../domain/new_order_tracker.dart';
import '../domain/order_board.dart';
import 'board_clock.dart';
import 'board_header_action.dart';
import 'board_order_card.dart';
import 'order_providers.dart';
import 'order_timer_badge.dart';
import 'orders_board.dart';

/// The live board (P1-F02): active orders by status, a new order rings and
/// is highlighted until tapped, and each card opens its details on tap.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  final _tracker = NewOrderTracker();
  final _highlight = <String>{};
  final _expanded = <String>{};
  bool _soundOn = false;
  late final BoardClock _clock = BoardClock(ref.read(clockProvider));

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _tapped(String id) => setState(() {
    _highlight.remove(id);
    if (!_expanded.remove(id)) _expanded.add(id);
  });

  void _onOrders(List<BoardOrder> orders) {
    final fresh = _tracker.arrived([for (final b in orders) b.order]);
    if (fresh.isEmpty) return;
    setState(() => _highlight.addAll(fresh));
    if (_soundOn) ref.read(newOrderAlertProvider).play();
  }

  // Browsers block sound until the user interacts (ASSETS.md 4.5).
  void _toggleSound() {
    setState(() => _soundOn = !_soundOn);
    if (_soundOn) ref.read(newOrderAlertProvider).enable();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(boardOrdersProvider, (_, next) {
      if (next.value case final orders?) _onOrders(orders);
    });
    // Load prices with the board, so cards are re-checked as they appear.
    ref.listen(pricingDataProvider, (_, _) {});
    final orders = ref.watch(boardOrdersProvider);
    final narrow = MediaQuery.sizeOf(context).width < boardTabsBelow;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.orders),
        actions: [
          if (orders.value case final list?)
            LateCount(orders: list, now: _clock),
          BoardHeaderAction(
            narrow: narrow,
            icon: Icons.history,
            label: AppStrings.history,
            onPressed: () => context.push('/history'),
          ),
          BoardHeaderAction(
            narrow: narrow,
            icon: _soundOn ? Icons.volume_up : Icons.volume_off,
            label: _soundOn ? AppStrings.soundOn : AppStrings.enableSound,
            onPressed: _toggleSound,
          ),
          BoardHeaderAction(
            narrow: narrow,
            icon: Icons.logout,
            label: AppStrings.signOut,
            onPressed: ref.read(staffAuthProvider).signOut,
          ),
        ],
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(AppStrings.ordersLoadError)),
        data: (list) => list.isEmpty
            ? const Center(child: Text(AppStrings.noOrders))
            : OrdersBoard(
                orders: list,
                cardBuilder: (context, b) => BoardOrderCard(
                  entry: b,
                  now: _clock,
                  highlight: _highlight.contains(b.id),
                  expanded: _expanded.contains(b.id),
                  onTap: () => _tapped(b.id),
                ),
              ),
      ),
      bottomNavigationBar: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text(AppStrings.credit, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
