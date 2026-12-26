import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

// Each Flutter engine owns a different view, even when its window is hidden.
Future<Window> windowForCurrentEngine() async {
  final address = await const MethodChannel('gopeed/window_host').invokeMethod<int>('getHandle');
  if (address == null || address == 0) throw StateError('No window for this Flutter engine');
  return Window.createWithNativeWindow(Pointer<Void>.fromAddress(address)) ??
      (throw StateError('Could not attach to the Flutter window'));
}

// Platform.operatingSystemVersion queries WMI on Windows without an internal
// cache, and the window frame reads it on every rebuild.
final String _operatingSystemVersion = Platform.operatingSystemVersion;

String? get currentOperatingSystemVersion => _operatingSystemVersion;
