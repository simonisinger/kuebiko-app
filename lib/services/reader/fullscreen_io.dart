import 'package:flutter/services.dart';

/// Status and navigation bar away; a swipe from the edge brings them back for a moment.
Future<void> setFullscreen(bool on) => on
    ? SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky)
    : SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
