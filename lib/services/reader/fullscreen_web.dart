import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Some browsers put their own controls over the full screen, Safari on the iPad an X in the corner.
Stream<void> fullscreenLeft() => const web.EventStreamProvider<web.Event>(
  'fullscreenchange',
).forTarget(web.document).where((_) => web.document.fullscreenElement == null);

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
