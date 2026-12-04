import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:storefront/core/strings/app_strings.dart';

/// Sets a viewport of [width] × [height] logical pixels for this test.
void setViewport(WidgetTester tester, double width, [double height = 1600]) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Pumps [page] at `/` in a router (with stub `/checkout`, `/cart` and
/// `/product/:id` routes) in [language], with its reading direction.
Future<GoRouter> pumpPage(
  WidgetTester tester,
  ProviderContainer container,
  Widget page, {
  AppLanguage language = AppLanguage.en,
}) async {
  AppStrings.current = language;
  addTearDown(() => AppStrings.current = AppLanguage.en);
  Widget stub(String name) => Scaffold(body: Text('route:$name'));
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(path: '/checkout', builder: (_, _) => stub('checkout')),
      GoRoute(path: '/cart', builder: (_, _) => stub('cart')),
      GoRoute(path: '/product/:id', builder: (_, s) => stub(s.uri.toString())),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => Directionality(
          textDirection: language.isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
