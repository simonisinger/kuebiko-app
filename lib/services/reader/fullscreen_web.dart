import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The Fullscreen API of the browser. It needs a tap of the user, which hiding the menu is. Safari on the iPhone
/// does not offer it for pages; as an installed web app there is no address bar anyway.
Future<void> setFullscreen(bool on) async {
  final document = web.document;
  try {
    if (on && document.fullscreenEnabled && document.fullscreenElement == null) {
      await document.documentElement?.requestFullscreen().toDart;
    } else if (!on && document.fullscreenElement != null) {
      await document.exitFullscreen().toDart;
    }
  } catch (_) {
    // refused by the browser: the page simply stays as it is
  }
}
