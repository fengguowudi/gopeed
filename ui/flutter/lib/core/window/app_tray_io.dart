import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart' as tray;

import '../../util/log_util.dart';

/// Native handles belong to the main isolate and are released together.
class PlatformTray {
  tray.TrayIcon? _icon;
  tray.ListenerId? _listener;
  tray.Menu? _menu;
  final _items = <int, tray.MenuItem>{};
  final _listeners = <tray.MenuItem, tray.ListenerId>{};

  /// The menu structure and actions are fixed; only labels change with locale.
  void update(AsyncCallback show, List<(String, AsyncCallback?)?> entries) {
    final current = _icon;
    if (current != null) {
      for (final entry in _items.entries) {
        entry.value.label = entries[entry.key]!.$1;
      }
      // Publish a new D-Bus layout revision without invalidating GTK item IDs.
      if (Platform.isLinux) current.setContextMenu(_menu);
      return;
    }

    try {
      final menu = _menu = tray.Menu.create() ?? (throw StateError('Cannot create tray menu'));
      for (final (index, entry) in entries.indexed) {
        if (entry == null) {
          menu.addSeparator();
          continue;
        }
        final (label, action) = entry;
        final item = tray.MenuItem.createWithLabelAndType(label, tray.MenuItemType.normal);
        if (item == null) throw StateError('Cannot create tray menu item');
        _items[index] = item;
        menu.addItem(item);
        if (action == null) continue;
        final id = item.addListener((event) {
          if (event is tray.MenuItemClickedEvent) _dispatch(action);
        });
        if (id == 0) throw StateError('Cannot register tray menu action');
        _listeners[item] = id;
      }
      if (menu.itemCount != entries.length) throw StateError('Incomplete tray menu');

      final icon = _icon = tray.TrayIcon.create() ?? (throw StateError('Cannot create tray icon'));
      final image = _loadIcon() ?? (throw StateError('Cannot load tray icon'));
      try {
        icon
          ..isIconTemplate = Platform.isMacOS
          ..icon = image;
      } finally {
        // The native tray retains its own shared reference to the image.
        image.dispose();
      }
      if (!Platform.isLinux) icon.setTooltip('Gopeed');
      // Windows uses a separate native menu owner for outside-click dismissal.
      // Never show/focus the app in response to a right click or menu close.
      icon
        ..setContextMenu(menu)
        ..setContextMenuTrigger(tray.ContextMenuTrigger.rightClicked);
      final id = icon.addListener((event) {
        if (event is tray.TrayIconClickedEvent) _dispatch(show);
      });
      if (id == 0) throw StateError('Cannot register tray click listener');
      _listener = id;
      if (!icon.setVisible(true)) throw StateError('Cannot show tray icon');
    } catch (_) {
      dispose();
      rethrow;
    }
  }

  void _dispatch(AsyncCallback action) {
    // Exit can dispose the tray. Let the native event finish delivering first.
    Timer.run(() async {
      if (_icon == null) return;
      try {
        await action();
      } catch (error, stackTrace) {
        logger.w('Tray action failed', error: error, stackTrace: stackTrace);
      }
    });
  }

  tray.Image? _loadIcon() {
    if (Platform.isWindows) return tray.ImageAsset.fromAsset('assets/tray_icon/icon.ico');
    if (Platform.isMacOS) return tray.ImageAsset.fromAsset('assets/tray_icon/icon_mac.png');
    if (Platform.isLinux) {
      final flatpakOrSnap = Platform.environment.containsKey('FLATPAK_ID') || Platform.environment.containsKey('SNAP');
      if (flatpakOrSnap) {
        final named = _loadLinuxIconName('com.gopeed.Gopeed');
        if (named != null) return named;
      }
      return tray.ImageAsset.fromAsset('assets/tray_icon/icon.png');
    }
    return null;
  }

  tray.Image? _loadLinuxIconName(String name) {
    final env = Platform.environment;
    final snap = env['SNAP'];
    final dataDirs = <String>[
      ...?env['XDG_DATA_DIRS']?.split(':'),
      '/app/share',
      if (snap != null) ...['$snap/usr/share', '$snap/share'],
      '/usr/local/share',
      '/usr/share',
    ];
    const sizes = ['48x48', '64x64', '32x32', '128x128', '256x256', '24x24'];
    final candidates = <String>[
      if (snap != null) '$snap/meta/gui/$name.png',
      for (final dir in dataDirs) ...[
        for (final size in sizes) '$dir/icons/hicolor/$size/apps/$name.png',
        '$dir/icons/hicolor/scalable/apps/$name.svg',
        '$dir/pixmaps/$name.png',
      ],
    ];
    for (final path in candidates) {
      if (path.startsWith('/') && File(path).existsSync()) {
        final image = tray.Image.fromFile(path);
        if (image != null) return image;
      }
    }
    return null;
  }

  void dispose() {
    final icon = _icon;
    _icon = null;
    final listener = _listener;
    _listener = null;
    if (listener != null) icon?.removeListener(listener);
    _listeners.forEach((item, id) => item.removeListener(id));
    _listeners.clear();
    icon?.setContextMenu(null);
    icon?.dispose();
    _menu?.dispose();
    _menu = null;
    for (final item in _items.values) {
      item.dispose();
    }
    _items.clear();
  }
}
