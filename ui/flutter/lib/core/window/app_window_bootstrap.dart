import 'dart:async';
import 'dart:ui' show AppExitType;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Colors;
import 'package:window_manager/window_manager.dart';

import '../../api/model/downloader_config.dart';
import '../../l10n/l10n.dart';
import '../../shared/theme/app_design_tokens.dart';
import 'app_window_chrome.dart';
import 'app_window_payload.dart';
import 'app_window_platform.dart';

abstract final class AppWindowBootstrap {
  // desktop_multi_window starts a separate Dart isolate for each window.
  static Window? _window;
  static Window get window => _window ?? (throw StateError('Desktop window is not initialized'));
  static bool _maximizeOnShow = false;

  @visibleForTesting
  static void debugSetWindow(Window? value) {
    _window = value;
    _maximizeOnShow = false;
  }

  static Future<void> setLinuxProgressWindowSize(Size size) => const MethodChannel(
    'gopeed/progress_window',
  ).invokeMethod<void>('setSize', {'width': size.width.round(), 'height': size.height.ceil()});

  static bool get appliesStartupWindowMode =>
      defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS;

  static Future<void> _configure(String title, Size size) async {
    _window ??= await windowForCurrentEngine();
    if (AppWindowChrome.usesCustomChrome) {
      window.setFrameless(true);
    } else {
      window.titleBarStyle = TitleBarStyle.hidden;
    }
    window
      ..title = title
      ..backgroundColor = Colors.transparent.toNative()
      ..setSize(size.toNative(), false)
      ..center();
    if (appliesStartupWindowMode) window.hasShadow = true;
  }

  static Future<void> setupMainWindow({bool hidden = false}) async {
    if (!AppWindowChrome.isDesktopWindow) return;
    await _configure('Gopeed', const Size(1024, 768));
    if (!hidden && !appliesStartupWindowMode) showMainWindow();
  }

  static Future<void> exitApplication() async {
    // Windows must destroy the HWND and its Flutter controller before the message loop exits.
    if (defaultTargetPlatform == TargetPlatform.windows) {
      if (!window.close()) throw StateError('Cannot close the main window');
      return;
    }
    // Closing the last NSWindow alone leaves the app running without a tray.
    await WidgetsBinding.instance.exitApplication(AppExitType.required);
  }

  static void showMainWindow() {
    window
      ..show()
      ..focus();
    // Maximizing a hidden HWND shows it, so defer until the first explicit show.
    if (_maximizeOnShow) {
      _maximizeOnShow = false;
      window.maximize();
    }
  }

  static void restoreMainWindowState(WindowStateConfig state, {required bool hidden}) {
    final width = state.width;
    final height = state.height;
    if (width != null && height != null && width > 0 && height > 0) {
      window
        ..setSize(Size(width, height).toNative(), false)
        ..center();
    }
    if (!hidden && state.isMaximized) window.maximize();
  }

  static void maximizeOnFirstShow(WindowStateConfig state) {
    _maximizeOnShow = defaultTargetPlatform == TargetPlatform.windows && state.isMaximized;
  }

  static Future<void> setupSubWindow(AppWindowType type, {String localeConfig = ''}) async {
    if (!AppWindowChrome.isDesktopWindow) return;
    final size = switch (type) {
      AppWindowType.downloadProgress => AppDesignTokens.downloadProgressWindowSize,
      AppWindowType.createTask => AppDesignTokens.childWindowSize,
      _ => const Size(900, 640),
    };
    if (type == AppWindowType.downloadProgress && defaultTargetPlatform == TargetPlatform.linux) {
      await setLinuxProgressWindowSize(size);
    }
    await _configure(subWindowTitle(type, appLocalizationsFor(localeConfig)), size);
    if (type == AppWindowType.downloadProgress) {
      window
        ..isResizable = false
        ..isMaximizable = false;
    }
    final child = window;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSubWindowInForeground(child));
  }

  static String subWindowTitle(AppWindowType type, AppLocalizations l10n) => switch (type) {
    AppWindowType.createTask => 'Gopeed - ${l10n.create}',
    AppWindowType.downloadProgress => l10n.downloadProgressTitle,
    _ => 'Gopeed',
  };

  static Future<void> _showSubWindowInForeground(Window child) async {
    final pulse = defaultTargetPlatform == TargetPlatform.windows;
    // A browser can reclaim the foreground while the child engine starts.
    if (pulse) child.isAlwaysOnTop = true;
    try {
      child
        ..show()
        ..focus();
      if (pulse) await Future<void>.delayed(const Duration(milliseconds: 180));
    } finally {
      if (pulse) child.isAlwaysOnTop = false;
    }
    if (pulse && child.isVisible) child.focus();
  }
}
