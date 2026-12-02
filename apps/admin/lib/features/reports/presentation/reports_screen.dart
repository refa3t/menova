import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../data/sales_report_provider.dart';
import '../domain/sales_report.dart';
import 'daily_sales_chart.dart';
import 'report_parts.dart';

/// The owner's reports (P3-08): totals, daily and weekly sales, best sellers
/// and the most requested add-ons over the chosen period.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  var _days = 30;
  var _dailyTable = false;

  /// The last report shown: kept, dimmed, while another period loads.
  SalesReport? _shown;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(salesReportProvider(_days));
    if (async.value case final r?) _shown = r;
    final loading = async.isLoading;
    // A failed read never leaves older figures on screen.
    final failed = async.hasError && !loading;
    final report = failed ? null : async.value ?? (loading ? _shown : null);
    void reload() => ref.invalidate(salesReportProvider(_days));

    return Scaffold(
      appBar: AdminAppBar(
        title: const Text(AppStrings.reports),
        actions: [
          IconButton(
            tooltip: AppStrings.refresh,
            onPressed: loading ? null : reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // One row of filters above everything they scope.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SegmentedButton<int>(
                  segments: [
                    for (final d in reportPeriods)
                      ButtonSegment(
                        value: d,
                        label: Text(AppStrings.lastDaysLabel(d)),
                      ),
                  ],
                  selected: {_days},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _days = s.first),
                ),
              ),
              const SizedBox(height: 16),
              if (report != null)
                AnimatedOpacity(
                  opacity: loading ? 0.5 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: _ReportBody(
                    report,
                    dailyTable: _dailyTable,
                    onToggleDaily: () =>
                        setState(() => _dailyTable = !_dailyTable),
                  ),
                )
              else if (failed)
                Column(
                  children: [
                    const Text(AppStrings.loadError),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: reload,
                      child: const Text(AppStrings.refresh),
                    ),
                  ],
                )
              else
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody(
    this.report, {
    required this.dailyTable,
    required this.onToggleDaily,
  });

  final SalesReport report;
  final bool dailyTable;
  final VoidCallback onToggleDaily;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final t = report.totals;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.period(report.from, report.lastDay),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(AppStrings.reportsNote, style: muted),
        if (report.excluded > 0)
          Text(AppStrings.excluded(report.excluded), style: muted),
        if (report.unreadable > 0)
          Text(
            AppStrings.unreadable(report.unreadable),
            style: muted?.copyWith(color: theme.colorScheme.error),
          ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, box) {
            // Two to a row on a phone.
            final w = min(220.0, (box.maxWidth - 12) / 2);
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                StatTile(
                  AppStrings.ordersLabel,
                  AppStrings.grouped(t.orders),
                  w,
                ),
                StatTile(AppStrings.salesLabel, AppStrings.amount(t.sales), w),
                StatTile(
                  AppStrings.deliveryFees,
                  AppStrings.amount(t.delivery),
                  w,
                ),
                StatTile(
                  AppStrings.discounts,
                  AppStrings.amount(t.discount),
                  w,
                ),
                StatTile(
                  AppStrings.averageOrder,
                  AppStrings.amount(t.average),
                  w,
                ),
              ],
            );
          },
        ),
        if (t.orders == 0)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Text(AppStrings.noSales, textAlign: TextAlign.center),
          )
        else ...[
          ReportSection(
            AppStrings.dailySales,
            action: TextButton(
              onPressed: onToggleDaily,
              child: Text(
                dailyTable ? AppStrings.showChart : AppStrings.showTable,
              ),
            ),
          ),
          if (dailyTable)
            ReportTable(
              columns: const [
                AppStrings.dayCol,
                AppStrings.ordersLabel,
                AppStrings.salesCol,
              ],
              rows: [
                for (final d in report.days.reversed)
                  [
                    AppStrings.day(d.start),
                    AppStrings.grouped(d.totals.orders),
                    AppStrings.pounds(d.totals.sales),
                  ],
              ],
            )
          else
            DailySalesChart(report.days),
          const ReportSection(
            AppStrings.weeklySales,
            note: AppStrings.weekNote,
          ),
          ReportTable(
            columns: const [
              AppStrings.weekCol,
              AppStrings.ordersLabel,
              AppStrings.salesCol,
              AppStrings.averageCol,
            ],
            rows: [
              for (final w in report.weeks.reversed)
                [
                  AppStrings.week(w.start),
                  AppStrings.grouped(w.totals.orders),
                  AppStrings.pounds(w.totals.sales),
                  AppStrings.pounds(w.totals.average),
                ],
            ],
          ),
          const ReportSection(
            AppStrings.bestSellers,
            note: AppStrings.bestSellersNote,
          ),
          RankList(report.bestSellers.take(10).toList()),
          const ReportSection(
            AppStrings.topAddOns,
            note: AppStrings.addOnsNote,
          ),
          if (report.addOns.isEmpty)
            const Text('—', textAlign: TextAlign.center)
          else
            RankList(report.addOns.take(10).toList()),
        ],
      ],
    );
  }
}
