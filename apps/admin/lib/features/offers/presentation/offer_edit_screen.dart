import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../../../core/widgets/form_parts.dart';
import '../../audit/data/audit_providers.dart';
import '../../audit/domain/audited_writer.dart';
import '../../auth/data/auth_providers.dart';
import '../../catalog/data/catalog_providers.dart';
import '../data/offers_providers.dart';
import '../domain/offer_form.dart';
import '../domain/offer_list.dart';

/// Creates or edits an automatic offer or a coupon (P3-09), checked like
/// the Firestore rules before an audited save. A coupon's code is set once
/// (it is its id) and its use count is never edited here.
class OfferEditScreen extends ConsumerStatefulWidget {
  const OfferEditScreen({super.key, required this.list, this.id});

  final OfferList list;

  /// Null for a new one.
  final String? id;

  @override
  ConsumerState<OfferEditScreen> createState() => _OfferEditScreenState();
}

class _OfferEditScreenState extends ConsumerState<OfferEditScreen> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _value = TextEditingController();
  final _minOrder = TextEditingController();
  final _maxDiscount = TextEditingController();
  final _code = TextEditingController();
  final _maxUses = TextEditingController();
  var _kind = OfferKind.percent;
  String? _categoryId;
  DateTime? _start;

  /// The last day it runs (inclusive).
  DateTime? _end;
  var _active = true;
  Offer? _original;
  var _loaded = false;
  var _saving = false;
  List<String> _issues = const [];

  bool get _coupon => widget.list == OfferList.coupons;

  @override
  void dispose() {
    for (final c in [
      _nameAr,
      _nameEn,
      _value,
      _minOrder,
      _maxDiscount,
      _code,
      _maxUses,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(Offer? o) {
    if (_loaded) return;
    _loaded = true;
    if (o == null) return;
    _original = o;
    _nameAr.text = o.names['ar'] ?? o.name;
    _nameEn.text = o.names['en'] ?? '';
    _kind = o.kind;
    _value.text = offerValueText(o);
    _categoryId = o.categoryId;
    _minOrder.text = o.minSubtotal == 0 ? '' : AppStrings.egp(o.minSubtotal);
    _maxDiscount.text = o.maxDiscount == null
        ? ''
        : AppStrings.egp(o.maxDiscount!);
    if (o.startsAtMs case final s?) {
      _start = DateTime.fromMillisecondsSinceEpoch(s);
    }
    if (o.endsAtMs case final e?) _end = lastDayOf(e);
    _active = o.isActive;
    _code.text = o.code ?? '';
    _maxUses.text = o.maxUses == null ? '' : '${o.maxUses}';
  }

  OfferFormInput get _input => OfferFormInput(
    list: widget.list,
    nameAr: _nameAr.text,
    nameEn: _nameEn.text,
    kind: _kind,
    value: _value.text,
    categoryId: _categoryId,
    minOrder: _minOrder.text,
    maxDiscount: _maxDiscount.text,
    start: _start,
    lastDay: _end,
    isActive: _active,
    code: _code.text,
    maxUses: _maxUses.text,
  );

  Future<void> _save(List<Offer> existing) async {
    final who = ref.read(grantedAdminProvider);
    if (who == null || _saving) return;
    final result = buildOffer(
      input: _input,
      original: _original,
      existing: existing,
      categoryIds: ref.read(definitionsProvider).keys.toSet(),
      newId: () => ref.read(offersReaderProvider).newOfferId(),
    );
    setState(() => _issues = result.issues);
    final offer = result.offer;
    if (offer == null) return;
    setState(() => _saving = true);
    final saved = await runWithFeedback(
      ScaffoldMessenger.of(context),
      () => ref
          .read(auditedWriterProvider)
          .apply(who, widget.list.saveChange(offer, before: _original)),
      done: AppStrings.saved,
    );
    if (!mounted) return;
    if (saved) {
      context.pop();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (start ? _start : _end) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  String get _title => widget.id == null
      ? (_coupon ? AppStrings.newCoupon : AppStrings.newOffer)
      : (_coupon ? AppStrings.editCoupon : AppStrings.editOffer);

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(offersProvider(widget.list)).value;
    if (all == null) return const LoadingPage();
    final id = widget.id;
    final current = id == null
        ? null
        : all.where((o) => o.id == id).firstOrNull;
    if (id != null && current == null) {
      return const MessagePage(AppStrings.loadError);
    }
    _load(current);
    final defs = ref.watch(definitionsProvider);
    final theme = Theme.of(context);
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AdminAppBar(title: Text(_title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_coupon) ...[
                _CouponCodeField(controller: _code, current: current),
                gap,
              ],
              NameFields(arabic: _nameAr, english: _nameEn),
              const SizedBox(height: 20),
              Text(AppStrings.offerKind, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<OfferKind>(
                segments: [
                  for (final k in OfferKind.values)
                    ButtonSegment(value: k, label: Text(AppStrings.kind(k))),
                ],
                selected: {_kind},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _kind = s.first),
              ),
              gap,
              if (_kind != OfferKind.freeDelivery) ...[
                MoneyField(
                  controller: _value,
                  label: _kind == OfferKind.percent
                      ? AppStrings.percentValue
                      : AppStrings.amountValue,
                ),
                gap,
              ],
              DropdownButtonFormField<String?>(
                initialValue: _categoryId,
                decoration: const InputDecoration(
                  labelText: AppStrings.appliesTo,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text(AppStrings.wholeOrder),
                  ),
                  for (final d in defs.values)
                    DropdownMenuItem(value: d.id, child: Text(d.name)),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              gap,
              MoneyField(controller: _minOrder, label: AppStrings.minOrder),
              gap,
              if (_kind != OfferKind.amount) ...[
                MoneyField(
                  controller: _maxDiscount,
                  label: AppStrings.maxDiscountField,
                ),
                gap,
              ],
              _DateRow(
                label: AppStrings.startDate,
                date: _start,
                onPick: () => _pickDate(start: true),
                onClear: () => setState(() => _start = null),
              ),
              _DateRow(
                label: AppStrings.endDate,
                date: _end,
                onPick: () => _pickDate(start: false),
                onClear: () => setState(() => _end = null),
              ),
              if (_coupon) ...[
                gap,
                TextField(
                  controller: _maxUses,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: AppStrings.maxUsesField,
                  ),
                ),
              ],
              gap,
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(AppStrings.activeLabel),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              if (_issues.isNotEmpty) ...[gap, IssueList(_issues)],
            ],
          ),
        ),
      ),
      bottomNavigationBar: SaveBar(saving: _saving, onSave: () => _save(all)),
    );
  }
}

/// A coupon's code: typed once, then fixed (it is the coupon's id), with
/// its use count.
class _CouponCodeField extends StatelessWidget {
  const _CouponCodeField({required this.controller, required this.current});

  final TextEditingController controller;

  /// The saved coupon, null for a new one.
  final Offer? current;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: controller,
        enabled: current == null,
        textDirection: TextDirection.ltr,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          labelText: AppStrings.couponCodeLabel,
        ),
      ),
      if (current case final c?)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            AppStrings.usedTimes(c.uses, c.maxUses),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
    ],
  );
}

/// A date with «pick» and, when set, «clear».
class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.label,
    required this.date,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          '$label: ${date == null ? AppStrings.noDate : AppStrings.day(date!)}',
        ),
      ),
      TextButton(onPressed: onPick, child: const Text(AppStrings.pick)),
      if (date != null)
        TextButton(onPressed: onClear, child: const Text(AppStrings.clear)),
    ],
  );
}
