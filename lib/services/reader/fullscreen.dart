import 'package:flutter/foundation.dart';

import 'fullscreen_io.dart' if (dart.library.js_interop) 'fullscreen_web.dart' as platform;

/// Hides the bars of the system (app) or of the browser (web app) while a book is read, and shows them again.
/// Tests replace it.
Future<void> Function(bool on) setFullscreen = platform.setFullscreen;

/// Handys and tablets, also in the browser: on a computer the bars stay.
bool get touchDevice => defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
