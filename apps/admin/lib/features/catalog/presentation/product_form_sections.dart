import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/form_parts.dart';
import '../domain/product_form.dart';

/// The category of a product: a choice for a new one, fixed text after.
class ProductCategoryField extends StatelessWidget {
  const ProductCategoryField({
    super.key,
    required this.definitions,
    required this.current,
    required this.isNew,
    required this.onChanged,
  });

  final Map<String, CategoryDefinition> definitions;
  final CategoryDefinition current;
  final bool isNew;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (!isNew) {
      return Text(
        '${AppStrings.category}: ${current.names['ar'] ?? current.name}',
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: current.id,
      decoration: const InputDecoration(labelText: AppStrings.category),
      items: [
        for (final d in definitions.values)
          DropdownMenuItem(value: d.id, child: Text(d.names['ar'] ?? d.name)),
      ],
      onChanged: onChanged,
    );
  }
}

/// Price differences of the sizes and option choices [def] offers.
class ProductPriceFields extends StatelessWidget {
  const ProductPriceFields({
    super.key,
    required this.def,
    required this.sizeDeltas,
    required this.optionDeltas,
    required this.fieldErrors,
  });

  final CategoryDefinition def;
  final Map<String, TextEditingController> sizeDeltas;
  final Map<String, TextEditingController> optionDeltas;
  final Map<String, String> fieldErrors;

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.titleSmall;
    Widget field(
      TextEditingController controller,
      String label,
      String path,
      double width,
    ) => SizedBox(
      width: width,
      child: MoneyField(
        controller: controller,
        label: label,
        error: fieldErrors[path],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (def.sizes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(AppStrings.sizePrices, style: heading),
          Wrap(
            spacing: 12,
            children: [
              for (final s in def.sizes)
                field(
                  sizeDeltas[s.id]!,
                  s.names['ar'] ?? s.name,
                  'sizeDeltas.${s.id}',
                  150,
                ),
            ],
          ),
        ],
        if (optionDeltas.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(AppStrings.optionPrices, style: heading),
          Wrap(
            spacing: 12,
            children: [
              for (final g in def.optionGroups)
                for (final c in g.choices)
                  field(
                    optionDeltas[c.id]!,
                    c.names['ar'] ?? c.name,
                    'optionDeltas.${c.id}',
                    180,
                  ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The product's group; a group [def] requires has no «none» choice.
class ProductGroupField extends StatelessWidget {
  const ProductGroupField({
    super.key,
    required this.def,
    required this.value,
    required this.error,
    required this.onChanged,
  });

  final CategoryDefinition def;
  final String? value;
  final String? error;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final required = productGroupRequired(def);
    return DropdownButtonFormField<String?>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: AppStrings.group,
        helperText: required ? AppStrings.groupNeeded(def) : null,
        errorText: error,
        errorMaxLines: 2,
      ),
      items: [
        if (!required)
          const DropdownMenuItem(value: null, child: Text(AppStrings.noGroup)),
        for (final g in def.productGroups)
          DropdownMenuItem(value: g.id, child: Text(g.names['ar'] ?? g.name)),
      ],
      onChanged: onChanged,
    );
  }
}

/// The default ingredients: quantity, removable, remove, and adding one of
/// [addable]. [onChanged] gets the whole new list.
class DefaultIngredientsEditor extends StatelessWidget {
  const DefaultIngredientsEditor({
    super.key,
    required this.defaults,
    required this.addable,
    required this.nameOf,
    required this.onChanged,
  });

  final List<ProductIngredient> defaults;
  final List<String> addable;
  final String Function(String ingredientId) nameOf;
  final ValueChanged<List<ProductIngredient>> onChanged;

  void _replace(int i, ProductIngredient d) =>
      onChanged([...defaults]..[i] = d);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(AppStrings.defaults, style: Theme.of(context).textTheme.titleSmall),
      for (final (i, d) in defaults.indexed)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(nameOf(d.ingredientId)),
          // Wraps on a phone instead of overflowing.
          subtitle: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('${AppStrings.qty}: '),
              IconButton(
                onPressed: d.qty > 1
                    ? () => _replace(i, copyDefault(d, qty: d.qty - 1))
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Text('${d.qty}'),
              IconButton(
                onPressed: () => _replace(i, copyDefault(d, qty: d.qty + 1)),
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 12),
              const Text(AppStrings.removable),
              Switch(
                value: d.removable,
                onChanged: (v) => _replace(i, copyDefault(d, removable: v)),
              ),
            ],
          ),
          trailing: IconButton(
            onPressed: () => onChanged([...defaults]..removeAt(i)),
            icon: const Icon(Icons.delete_outline),
          ),
        ),
      if (addable.isNotEmpty)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PopupMenuButton<String>(
            onSelected: (id) => onChanged([
              ...defaults,
              ProductIngredient(ingredientId: id, qty: 1, removable: true),
            ]),
            itemBuilder: (_) => [
              for (final id in addable)
                PopupMenuItem(value: id, child: Text(nameOf(id))),
            ],
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add),
                  SizedBox(width: 8),
                  Text(AppStrings.addIngredient),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
