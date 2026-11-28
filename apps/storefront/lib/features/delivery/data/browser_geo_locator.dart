// The browser's geolocation (asks the guest for permission); outside the
// web (tests) it reports the location as unavailable.
export 'browser_geo_locator_stub.dart'
    if (dart.library.js_interop) 'browser_geo_locator_web.dart';
