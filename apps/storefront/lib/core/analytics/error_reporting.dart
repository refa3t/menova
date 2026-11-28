import 'package:flutter/foundation.dart';

import 'analytics.dart';

/// Error logging for the trial (P1-H07): Crashlytics has no web support,
/// so unexpected errors are reported as an `app_error` event. Flutter's own
/// error handling still runs.
void reportErrorsTo(Analytics analytics) {
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    analytics.event('app_error', {
      'kind': 'flutter',
      'message': AppEvents.clip(details.exception),
    });
    previousOnError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    analytics.event('app_error', {
      'kind': 'async',
      'message': AppEvents.clip(error),
    });
    return false;
  };
}
