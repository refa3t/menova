import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../../../core/widgets/form_parts.dart';
import '../../audit/data/audit_providers.dart';
import '../../audit/domain/audited_writer.dart';
import '../../auth/data/auth_providers.dart';
import '../data/catalog_providers.dart';
import '../domain/store_settings_form.dart';

/// The owner's store settings (P3-05): where deliveries start and how they
/// are priced. The order rules price every new delivery from this document.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _perKm = TextEditingController();
  final _minFee = TextEditingController();
  final _maxKm = TextEditingController();
  StoreSettings? _original;
  int _dayEndHour = defaultDayEndHour;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_lat, _lng, _perKm, _minFee, _maxKm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(StoreSettings s) {
    if (_original != null) return;
    _original = s;
    _lat.text = '${s.location.lat}';
    _lng.text = '${s.location.lng}';
    _perKm.text = AppStrings.egp(s.delivery.perKm);
    _minFee.text = AppStrings.egp(s.delivery.minFee);
    _maxKm.text = '${s.delivery.maxDistanceMeters / 1000}';
    _dayEndHour = s.dayEndHour;
  }

  Future<void> _save() async {
    final who = ref.read(grantedAdminProvider);
    final original = _original;
    if (who == null || original == null || _saving) return;
    final after = parseStoreSettings(
      lat: _lat.text,
      lng: _lng.text,
      perKm: _perKm.text,
      minFee: _minFee.text,
      maxKm: _maxKm.text,
      dayEndHour: _dayEndHour,
    );
    if (after == null) {
      setState(() => _error = AppStrings.invalidNumber);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final saved = await runWithFeedback(
      ScaffoldMessenger.of(context),
      () => ref
          .read(auditedWriterProvider)
          .apply(who, storeSettingsChange(original, after)),
      done: AppStrings.saved,
    );
    if (saved) _original = after;
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(storeSettingsProvider).value;
    if (settings == null) return const LoadingPage();
    _load(settings);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.settings)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(AppStrings.storeLocation, style: text.titleMedium),
              const SizedBox(height: 8),
              _NumberField(_lat, AppStrings.lat),
              _NumberField(_lng, AppStrings.lng),
              SelectableText(
                'https://www.google.com/maps/search/?api=1&query='
                '${_lat.text},${_lng.text}',
                style: text.bodySmall,
              ),
              const SizedBox(height: 20),
              Text(AppStrings.deliveryNote, style: text.bodySmall),
              const SizedBox(height: 8),
              _NumberField(_perKm, AppStrings.perKm),
              _NumberField(_minFee, AppStrings.minFee),
              _NumberField(_maxKm, AppStrings.maxKm),
              const SizedBox(height: 8),
              _DayEndField(
                hour: _dayEndHour,
                onChanged: (h) => setState(() => _dayEndHour = h),
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SaveBar(saving: _saving, onSave: _save),
    );
  }
}

/// A signed decimal number (LTR), with room below it.
class _NumberField extends StatelessWidget {
  const _NumberField(this.controller, this.label);

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(labelText: label),
    ),
  );
}

/// The hour the business day ends («stop for the day» lasts until then).
class _DayEndField extends StatelessWidget {
  const _DayEndField({required this.hour, required this.onChanged});

  final int hour;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(AppStrings.dayEndHour, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(AppStrings.dayEndNote, style: text.bodySmall),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          initialValue: hour,
          decoration: const InputDecoration(labelText: AppStrings.dayEndHour),
          items: [
            for (var h = 0; h < 24; h++)
              DropdownMenuItem(value: h, child: Text(AppStrings.hourLabel(h))),
          ],
          onChanged: (h) {
            if (h != null) onChanged(h);
          },
        ),
      ],
    );
  }
}
