import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import '../../util/log_util.dart';
import '../../util/package_info.dart';
import '../../util/util.dart';
import 'app_tray_stub.dart' if (dart.library.io) 'app_tray_io.dart';

/// One per main-window controller. Window management stays with the owner.
class AppTray {
  AppTray({
    required this.showMainWindow,
    required this.openCreateTask,
    required this.startAll,
    required this.pauseAll,
    required this.openDownloadFolder,
    required this.navigate,
    required this.exit,
  });

  final AsyncCallback showMainWindow;
  final AsyncCallback openCreateTask;
  final AsyncCallback startAll;
  final AsyncCallback pauseAll;
  final AsyncCallback openDownloadFolder;
  final Future<void> Function(String route) navigate;
  final AsyncCallback exit;

  final _tray = PlatformTray();
  (String, String)? _locale;
  bool _disposed = false;

  /// Returns false if there is no working tray. A failed install can be retried.
  bool update(String localeConfig) {
    if (_disposed || !Util.isDesktop()) return false;
    try {
      final locale = appLocalizationsFor(localeConfig);
      final key = (localeConfig, locale.localeName);
      if (_locale == key) return true;

      _tray.update(showMainWindow, [
        (locale.show, showMainWindow),
        null,
        (locale.create, openCreateTask),
        (locale.startAll, startAll),
        (locale.pauseAll, pauseAll),
        (locale.openFolder, openDownloadFolder),
        (locale.setting, () => navigate('/settings')),
        null,
        (locale.donate, _donate),
        (_safeVersionLabel(locale.version), null),
        null,
        (locale.exit, exit),
      ]);
      _locale = key;
      return true;
    } catch (error, stackTrace) {
      logger.w('Tray update failed', error: error, stackTrace: stackTrace);
      return _locale != null;
    }
  }

  Future<void> _donate() async {
    if (!await launchUrl(Uri.parse('https://gopeed.com/docs/donate'))) {
      logger.w('Unable to open donation page');
    }
  }

  String _safeVersionLabel(String label) {
    try {
      return '$label（$appVersion）';
    } catch (_) {
      return label;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _tray.dispose();
  }
}
