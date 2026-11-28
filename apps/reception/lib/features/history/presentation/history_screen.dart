import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/time/clock.dart';
import '../domain/order_history.dart';
import 'day_summary_panel.dart';
import 'history_order_row.dart';
import 'history_providers.dart';

/// Orders of one day (today by default) in every status, newest first,
/// with a summary of the day and a search by reference, name or phone.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late DateTime _day = _today;
  final _search = TextEditingController();

  DateTime get _today => dayRange(ref.read(clockProvider).now()).from;

  bool get _isToday => _day == _today;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(today.year - 2),
      lastDate: today,
      helpText: AppStrings.pickDay,
    );
    if (picked != null) setState(() => _day = dayRange(picked).from);
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(dayOrdersProvider(_day));
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.history),
        actions: [
          if (!_isToday)
            TextButton(
              onPressed: () => setState(() => _day = _today),
              child: const Text(AppStrings.today),
            ),
          TextButton.icon(
            onPressed: _pickDay,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(AppStrings.day(_day), textDirection: TextDirection.ltr),
          ),
          TextButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text(AppStrings.backToOrders),
          ),
        ],
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(AppStrings.ordersLoadError)),
        data: _dayList,
      ),
      bottomNavigationBar: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text(AppStrings.credit, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  Widget _dayList(List<DayOrder> list) {
    final shown = filterOrders(list, _search.text);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DaySummaryPanel(
          title: AppStrings.summaryOf(_day, isToday: _isToday),
          summary: summarize([for (final d in list) d.order]),
        ),
        const SizedBox(height: 16),
        _SearchField(
          controller: _search,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const _Empty(AppStrings.noOrdersOnDay)
        else if (shown.isEmpty)
          const _Empty(AppStrings.noMatches)
        else
          for (final d in shown) HistoryOrderRow(entry: d),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: AppStrings.historySearch,
        prefixIcon: const Icon(Icons.search),
        border: const OutlineInputBorder(),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: AppStrings.clearSearch,
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
                icon: const Icon(Icons.clear),
              ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Text(text, textAlign: TextAlign.center),
  );
}
