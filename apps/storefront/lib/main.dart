import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsBinding, SemanticsHandle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/analytics/analytics.dart';
import 'core/analytics/data/firebase_app_analytics.dart';
import 'core/analytics/error_reporting.dart';
import 'core/perf/perf_monitor.dart';
import 'core/storage/storage_providers.dart';
import 'features/checkout/data/firebase_guest_identity.dart';
import 'features/checkout/data/firestore_order_gateway.dart';
import 'features/checkout/presentation/checkout_providers.dart';
import 'features/delivery/data/browser_geo_locator.dart';
import 'features/delivery/data/firestore_store_settings_repository.dart';
import 'features/delivery/data/osrm_route_service.dart';
import 'features/delivery/presentation/delivery_providers.dart';
import 'features/menu/data/firestore_menu_repository.dart';
import 'features/menu/presentation/menu_providers.dart';
import 'features/offers/data/firestore_offer_repository.dart';
import 'features/offers/presentation/offers_providers.dart';
import 'features/order/data/firestore_order_tracker.dart';
import 'features/order/presentation/order_providers.dart';
import 'firebase_options.dart';

/// Kept alive for the whole session when `?semantics` is set.
SemanticsHandle? acceptanceSemantics;

/// The composition root: every outside service the app uses is chosen here.
Future<void> main() async {
  // Clean URLs (/product/x) instead of /#/product/x; Hosting rewrites to index.
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Pages opened with push (category, product) show their own URL, so a
  // refresh or a shared link lands on the same page.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final query = Uri.base.queryParameters;
  // `?semantics` turns the accessibility tree on from the first frame, so
  // the acceptance run (tools/perf/acceptance.mjs) can tap by visible text.
  if (query.containsKey('semantics')) {
    acceptanceSemantics = SemanticsBinding.instance.ensureSemantics();
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final db = FirebaseFirestore.instance;
  // Menu browsing works from the local cache on weak connections (P1-A05).
  db.settings = const Settings(persistenceEnabled: true);
  final prefs = await SharedPreferences.getInstance();
  final analytics = FirebaseAppAnalytics(FirebaseAnalytics.instance);
  reportErrorsTo(analytics);
  runApp(
    ProviderScope(
      overrides: [
        ..._services(db, FirebaseAuth.instance, prefs, analytics),
        // `?perf` shows frame timings for measuring on a real phone. Read
        // once, so it lasts the session across in-app navigation.
        perfModeProvider.overrideWithValue(query.containsKey('perf')),
      ],
      child: const App(),
    ),
  );
}

List<Override> _services(
  FirebaseFirestore db,
  FirebaseAuth auth,
  SharedPreferences prefs,
  Analytics analytics,
) => [
  sharedPreferencesProvider.overrideWithValue(prefs),
  analyticsProvider.overrideWithValue(analytics),
  menuRepositoryProvider.overrideWithValue(FirestoreMenuRepository(db)),
  offerRepositoryProvider.overrideWithValue(FirestoreOfferRepository(db)),
  couponRepositoryProvider.overrideWithValue(FirestoreCouponRepository(db)),
  storeSettingsRepositoryProvider.overrideWithValue(
    FirestoreStoreSettingsRepository(db),
  ),
  geoLocatorProvider.overrideWithValue(const BrowserGeoLocator()),
  routeServiceProvider.overrideWithValue(OsrmRouteService()),
  guestIdentityProvider.overrideWithValue(FirebaseGuestIdentity(auth)),
  orderGatewayProvider.overrideWithValue(FirestoreOrderGateway(db)),
  orderTrackerProvider.overrideWithValue(FirestoreOrderTracker(db)),
];
