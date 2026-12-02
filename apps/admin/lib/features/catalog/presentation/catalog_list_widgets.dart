import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../domain/availability_changes.dart';
import '../domain/catalog_filters.dart';

/// The category chips («all» and one per definition) and the search field
/// of a catalog list.
class CatalogFilterBar extends StatelessWidget {
  const CatalogFilterBar({
    super.key,
    required this.definitions,
    required this.category,
    required this.onCategory,
    required this.onQuery,
    this.searchWidth = 240,
  });

  final Iterable<CategoryDefinition> definitions;

  /// The chosen category id, null for all.
  final String? category;
  final ValueChanged<String?> onCategory;

  /// Gets the trimmed query.
  final ValueChanged<String> onQuery;
  final double searchWidth;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      ChoiceChip(
        label: const Text(AppStrings.allCategories),
        selected: category == null,
        onSelected: (_) => onCategory(null),
      ),
      for (final d in definitions)
        ChoiceChip(
          label: Text(d.names['ar'] ?? d.name),
          selected: category == d.id,
          onSelected: (_) => onCategory(d.id),
        ),
      SizedBox(
        width: searchWidth,
        child: TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: AppStrings.searchProducts,
          ),
          onChanged: (q) => onQuery(q.trim()),
        ),
      ),
    ],
  );
}

/// One row of a catalog list: a selection box, its image, title and
/// subtitle, opening it on tap, and its availability controls.
class CatalogRecordTile<T> extends StatelessWidget {
  const CatalogRecordTile({
    super.key,
    required this.records,
    required this.record,
    required this.now,
    required this.asset,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.busy,
    required this.onSelect,
    required this.onOpen,
    required this.onSet,
    required this.onStopForDay,
  });

  final ListedRecords<T> records;
  final T record;

  /// The time the list decides availability for.
  final DateTime now;
  final Asset? asset;
  final String title;
  final String subtitle;
  final bool selected;

  /// While a bulk save runs: the row's controls are locked.
  final bool busy;
  final ValueChanged<bool> onSelect;
  final VoidCallback onOpen;
  final ValueChanged<bool> onSet;
  final VoidCallback onStopForDay;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      minTileHeight: 64,
      contentPadding: const EdgeInsetsDirectional.only(start: 4, end: 12),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: selected,
            onChanged: busy ? null : (v) => onSelect(v ?? false),
          ),
          CatalogThumb(asset: asset),
        ],
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: onOpen,
      trailing: AvailabilityControls(
        availableNow: records.isAvailableAt(record, now),
        stoppedUntil: records.stoppedUntil(record, now),
        onSet: busy ? null : onSet,
        onStopForDay: busy ? null : onStopForDay,
      ),
    ),
  );
}

/// «No matches», shown when the filters leave nothing.
class NoMatches extends StatelessWidget {
  const NoMatches({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: Text(AppStrings.noMatches)),
  );
}

/// A small square image of a record: the asset's original secure_url sized
/// by the widget (no Cloudinary transformations, CLAUDE.md 3.1), or a
/// neutral placeholder when there is none.
class CatalogThumb extends StatelessWidget {
  const CatalogThumb({super.key, required this.asset, this.size = 48});

  final Asset? asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Icon(
        Icons.image_outlined,
        size: size * 0.5,
        color: scheme.onSurfaceVariant,
        semanticLabel: AppStrings.noImage,
      ),
    );
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox.square(
        dimension: size,
        child: asset == null
            ? placeholder
            : Image.network(
                asset!.secureUrl,
                fit: BoxFit.cover,
                // Decoded at thumbnail size: the file stays the original.
                cacheWidth: (size * dpr).round(),
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Chips for the status filter.
class StatusFilterChips extends StatelessWidget {
  const StatusFilterChips({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final StatusFilter value;
  final ValueChanged<StatusFilter> onChanged;

  static String label(StatusFilter s) => switch (s) {
    StatusFilter.all => AppStrings.statusAll,
    StatusFilter.available => AppStrings.statusAvailable,
    StatusFilter.stopped => AppStrings.statusStopped,
    StatusFilter.drafted => AppStrings.statusDrafted,
  };

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final s in StatusFilter.values)
        ChoiceChip(
          label: Text(label(s)),
          selected: value == s,
          onSelected: (_) => onChanged(s),
        ),
    ],
  );
}

/// The bar shown while records are selected: count, select all shown,
/// clear, stop and start, and the progress of a running bulk save.
class BulkAvailabilityBar extends StatelessWidget {
  const BulkAvailabilityBar({
    super.key,
    required this.selected,
    required this.onSelectAllShown,
    required this.onClear,
    required this.onSet,
    this.onStopForDay,
    this.progress,
  });

  final int selected;
  final VoidCallback? onSelectAllShown;
  final VoidCallback onClear;
  final ValueChanged<bool> onSet;

  /// Stops the selected until the end of the business day.
  final VoidCallback? onStopForDay;

  /// (done, total) while saving; the buttons are locked meanwhile.
  final (int, int)? progress;

  @override
  Widget build(BuildContext context) {
    final busy = progress != null;
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(AppStrings.selectedCount(selected)),
                TextButton(
                  onPressed: busy ? null : onSelectAllShown,
                  child: const Text(AppStrings.selectAllShown),
                ),
                TextButton(
                  onPressed: busy ? null : onClear,
                  child: const Text(AppStrings.clearSelection),
                ),
                FilledButton.tonalIcon(
                  onPressed: busy ? null : () => onSet(false),
                  icon: const Icon(Icons.pause_circle_outline),
                  label: const Text(AppStrings.stopSelected),
                ),
                if (onStopForDay != null)
                  FilledButton.tonalIcon(
                    onPressed: busy ? null : onStopForDay,
                    icon: const Icon(Icons.bedtime_outlined),
                    label: const Text(AppStrings.stopForDay),
                  ),
                FilledButton.icon(
                  onPressed: busy ? null : () => onSet(true),
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text(AppStrings.startSelected),
                ),
              ],
            ),
            if (progress case (final done, final total)) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(value: total == 0 ? null : done / total),
              const SizedBox(height: 4),
              Text(AppStrings.bulkProgress(done, total)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A row's availability: its state («متاح», «غير متاح» or «موقوف حتى
/// 4:00 ص»), the stop/start switch and a menu with «إيقاف لنهاية اليوم».
class AvailabilityControls extends StatelessWidget {
  const AvailabilityControls({
    super.key,
    required this.availableNow,
    required this.stoppedUntil,
    required this.onSet,
    required this.onStopForDay,
  });

  /// Availability at the time the list is drawn (`isAvailableAt`).
  final bool availableNow;

  /// When the record comes back by itself, if it is stopped until a time.
  final DateTime? stoppedUntil;

  /// Null while a bulk save runs.
  final ValueChanged<bool>? onSet;
  final VoidCallback? onStopForDay;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        stoppedUntil != null
            ? AppStrings.stoppedUntil(stoppedUntil!)
            : availableNow
            ? AppStrings.available
            : AppStrings.unavailable,
      ),
      Switch(value: availableNow, onChanged: onSet),
      PopupMenuButton<void>(
        tooltip: AppStrings.moreActions,
        enabled: onStopForDay != null,
        itemBuilder: (_) => [
          PopupMenuItem<void>(
            onTap: onStopForDay,
            child: const Text(AppStrings.stopForDay),
          ),
        ],
      ),
    ],
  );
}

/// The availability switch of the edit screens. A record stopped until a
/// time shows it («موقوف حتى 4:00 ص») with the switch off; using the switch
/// ends that stop.
class AvailabilitySwitchTile extends StatelessWidget {
  const AvailabilitySwitchTile({
    super.key,
    required this.isAvailable,
    required this.until,
    required this.onChanged,
  });

  final bool isAvailable;
  final int? until;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final stopped = pendingUntil(
      isAvailable: isAvailable,
      unavailableUntil: until,
      now: now,
    );
    final on = availableAt(
      isAvailable: isAvailable,
      unavailableUntil: until,
      now: now,
    );
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        stopped != null
            ? AppStrings.stoppedUntil(stopped)
            : on
            ? AppStrings.available
            : AppStrings.unavailable,
      ),
      value: on,
      onChanged: onChanged,
    );
  }
}
