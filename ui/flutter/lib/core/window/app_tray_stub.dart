import 'package:flutter/foundation.dart';

/// Keeps the native plugin out of web builds.
class PlatformTray {
  void update(AsyncCallback show, List<(String, AsyncCallback?)?> entries) {}

  void dispose() {}
}
