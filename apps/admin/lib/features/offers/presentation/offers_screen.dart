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
import '../domain/offer_list.dart';

/// Automatic offers and coupons (P3-09): what each gives and when, whether
/// it runs now, and a switch to stop or restart it (audited).
class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AdminAppBar(title: Text(AppStrings.offers)),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            _OfferSection(OfferList.auto),
            SizedBox(height: 28),
            _OfferSection(OfferList.coupons),
          ],
        ),
      ),
    ),
  );
}

/// One list (automatic offers or coupons): its title, «new», and its
/// offers.
class _OfferSection extends ConsumerWidget {
  const _OfferSection(this.list);

  final OfferList list;

  bool get _coupons => list == OfferList.coupons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final offers = ref.watch(offersProvider(list));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _coupons ? AppStrings.coupons : AppStrings.autoOffers,
                    style: theme.textTheme.titleLarge,
                  ),
                  Text(
                    _coupons
                        ? AppStrings.couponsNote
                        : AppStrings.autoOffersNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () => context.push(
                _coupons ? '/offers/new?coupon=1' : '/offers/new',
              ),
              icon: const Icon(Icons.add),
              label: Text(
                _coupons ? AppStrings.newCoupon : AppStrings.newOffer,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        offers.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => const Text(AppStrings.loadError),
          data: (items) => items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    _coupons ? AppStrings.noCoupons : AppStrings.noOffers,
                  ),
                )
              : Column(children: [for (final o in items) _OfferTile(o)]),
        ),
      ],
    );
  }
}

/// One offer: what it gives, whether it runs now, and its switch.
class _OfferTile extends ConsumerWidget {
  const _OfferTile(this.offer);

  final Offer offer;

  /// Stops or restarts the offer (audited), reporting a failure.
  Future<void> _setActive(
    BuildContext context,
    WidgetRef ref,
    bool isActive,
  ) async {
    final who = ref.read(grantedAdminProvider);
    if (who == null) return;
    await runWithFeedback(
      ScaffoldMessenger.of(context),
      () => ref
          .read(auditedWriterProvider)
          .apply(who, offerActiveChange(offer, isActive)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = offer;
    final category = ref.watch(definitionsProvider)[o.categoryId]?.name;
    return Card(
      child: ListTile(
        title: Text(o.isCoupon ? '${o.code} · ${o.name}' : o.name),
        subtitle: Text(
          [
            AppStrings.offerSummary(o, category),
            [
              AppStrings.offerState(o, DateTime.now()),
              if (o.isCoupon) AppStrings.usedTimes(o.uses, o.maxUses),
            ].join(' · '),
          ].join('\n'),
        ),
        isThreeLine: true,
        trailing: Switch(
          value: o.isActive,
          onChanged: (on) => _setActive(context, ref, on),
        ),
        onTap: () => context.push(OfferList.editRouteOf(o)),
      ),
    );
  }
}
