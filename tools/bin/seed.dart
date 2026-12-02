// P1-A03: seeds a category's catalog from JSON into Firestore.
//
// Validates everything with the `core` models first and refuses to write if
// any referenced asset is missing (fail-closed). Writes as the logged-in
// Firebase CLI user (IAM owner) through the Firestore REST API, so no
// service-account key is needed and security rules stay locked for clients.
//
// Usage (from tools/):
//   dart run bin/seed.dart pizza --products seed/pizza_trial.json
//       [--allow-missing-final-images] [--dry-run] [--force]
// Products, ingredients and images edited from the admin panel are kept
// unless --force.
import 'dart:io';

import 'package:menova_tools/firestore_rest.dart';
import 'package:menova_tools/seed_files.dart';
import 'package:menova_tools/seed_plan.dart';

/// What the admin panel may take over; the seed leaves those documents
/// alone unless --force (phase 3).
const _adminOwned = ['products', 'ingredients', 'assets', 'categoryContent'];

Future<void> main(List<String> args) async {
  if (args.isEmpty) _usage();
  final category = args.first;
  final productsPath =
      _flagValue(args, '--products') ?? 'seed/${category}_products.json';
  final plan = planSeed(
    readSeedSources(category, productsPath),
    allowMissingFinal: args.contains('--allow-missing-final-images'),
  );
  if (plan.errors.isNotEmpty) {
    stderr.writeln('Seed refused, ${plan.errors.length} problem(s):');
    for (final e in plan.errors) {
      stderr.writeln('  - $e');
    }
    exit(1);
  }
  final missing = plan.missingFinal.length;
  stdout.writeln(
    '${plan.docs.length} documents validated'
    '${plan.isTemp ? ' (TEMP data, staging only)' : ''}'
    '${missing == 0 ? '' : ', $missing without final image'}',
  );
  if (args.contains('--dry-run')) return;

  final store = await FirestoreRestStore.staging();
  if (!args.contains('--force')) {
    await keepAdminEdits(store, plan.docs, _adminOwned);
  }
  await store.writeAll(plan.docs);
}

String? _flagValue(List<String> args, String flag) {
  final i = args.indexOf(flag);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}

Never _usage() {
  stderr.writeln(
    'usage: dart run bin/seed.dart <category> '
    '[--products <file>] [--allow-missing-final-images] [--dry-run]',
  );
  exit(64);
}
