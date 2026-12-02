import 'package:flutter/widgets.dart';

import '../domain/menu.dart';

/// Warms the image cache for every product card in the menu.
Future<void> precacheMenuImages(BuildContext context, Menu menu) async {
  final urls = {
    for (final c in menu.categories)
      for (final p in c.products) menu.cardImageUrl(p, c.definition),
  }.whereType<String>();
  await Future.wait([
    for (final url in urls)
      precacheImage(NetworkImage(url), context, onError: (_, _) {}),
  ]);
}
