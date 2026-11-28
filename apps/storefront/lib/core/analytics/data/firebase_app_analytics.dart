import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

import '../analytics.dart';

/// Google Analytics for Firebase (GA4 recommended event names where they
/// exist, so the standard funnel reports work).
class FirebaseAppAnalytics implements Analytics {
  const FirebaseAppAnalytics(this._analytics);

  final FirebaseAnalytics _analytics;

  @override
  void event(String name, [Map<String, Object> params = const {}]) {
    _analytics.logEvent(name: name, parameters: params).catchError((Object e) {
      debugPrint('analytics: $name not sent: $e');
    });
  }
}
