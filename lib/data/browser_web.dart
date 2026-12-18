import 'package:web/web.dart' as web;

/// A page cannot set the User-Agent, but the server lists it as name of the device.
String? browserUserAgent() => web.window.navigator.userAgent;
