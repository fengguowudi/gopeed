import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding, WidgetsBindingObserver, Locale;
import 'package:window_manager/window_manager.dart';

import '../../api/api.dart' as api;
import '../../api/model/downloader_config.dart';
import '../../api/model/request.dart';
import '../../core/libgopeed_boot.dart';
import '../../core/capabilities/app_capabilities.dart';
import '../../core/entry/app_startup_options.dart';
import '../../core/utils/file_explorer.dart';
import '../../core/window/app_tray.dart';
import '../../core/window/app_window_bootstrap.dart';
import '../../core/window/window_capability_transport.dart';
import '../../features/tasks/application/download_progress_window_controller.dart';
import '../../features/tasks/application/pending_update_task.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/app_toast.dart';
import '../../util/package_info.dart';
import '../../util/updater.dart';
import '../../util/util.dart';
import '../../util/browser_extension_host/browser_extension_host.dart';
import '../../util/log_util.dart';
import '../../util/scheme_register/scheme_register.dart';
import '../rpc/host_rpc_service.dart';
import '../router/app_router.dart';
import 'app_runtime_controller.dart';

String startupExecutablePath(String path, {required bool windows}) {
  return windows && path.contains(' ') ? '"$path"' : path;
}

final appPlatformControllerProvider = AsyncNotifierProvider<AppPlatformController, AppPlatformState>(
  AppPlatformController.new,
);

class AppPlatformState {
  const AppPlatformState({
    this.started = false,
    this.launchAtStartup = false,
    this.updateStatus = AppUpdateStatus.idle,
    this.latestVersion,
    this.updateError,
  });

  final bool started;
  final bool launchAtStartup;
  final AppUpdateStatus updateStatus;
  final VersionInfo? latestVersion;
  final String? updateError;
}

enum AppUpdateStatus { idle, checking, upToDate, available, failed }

class AppPlatformController extends AsyncNotifier<AppPlatformState> with WidgetsBindingObserver {
  @protected
  bool get isDesktop => Util.isDesktop();

  bool _started = false;
  AppTray? _tray;
  bool _trayAvailable = false;
  bool _exiting = false;
  bool _wasMaximized = false;
  bool _wasMinimized = false;
  ListenerId? _windowListener;
  Window get _window => AppWindowBootstrap.window;
  WindowStateConfig? _windowStateAwaitingRestore;
  bool _updateInitialized = false;
  bool _launchAtStartup = false;
  bool _hideTaskbarEntry = false;
  AppUpdateStatus _updateStatus = AppUpdateStatus.idle;
  VersionInfo? _latestVersion;
  String? _updateError;
  Future<VersionInfo?>? _checkUpdateFuture;
  late final void Function() _windowsResizeSave = Util.debounce(() async {
    if (!ref.mounted || _exiting || _window.isMinimized || _window.isMaximized) return;
    final size = _window.size.toSize();
    await ref.read(appRuntimeControllerProvider.notifier).updateExtraConfig((extra) {
      extra.windowState
        ..width = size.width
        ..height = size.height;
    });
  }, 500);

  @override
  Future<AppPlatformState> build() async {
    ref.listen(appRuntimeControllerProvider, (_, next) {
      unawaited(
        _handleRuntimeChange(next.value).catchError((Object error, StackTrace stackTrace) {
          if (ref.mounted) state = AsyncValue.error(error, stackTrace);
        }),
      );
    });
    ref.onDispose(() {
      if (!_started) return;
      _started = false;
      _disposeTray();
      _removeWindowListener();
      unawaited(HostRpcService.instance.stop());
      unawaited(AppWindowCapabilityHost.instance.stop());
    });
    final runtime = ref.read(appRuntimeControllerProvider).value;
    if (runtime == null || kIsWeb) {
      return _snapshot();
    }
    if (!isDesktop) {
      _scheduleInitialUpdateCheck();
      return _snapshot();
    }
    if (_started) {
      return _snapshot();
    }
    await _start();
    _scheduleInitialUpdateCheck();
    return _snapshot();
  }

  Future<void> _handleRuntimeChange(AppRuntimeState? runtime) async {
    if (runtime == null || kIsWeb || _exiting) return;
    if (!isDesktop) {
      _scheduleInitialUpdateCheck();
      return;
    }
    if (!_started) {
      await _start();
      _scheduleInitialUpdateCheck();
      _emit();
      return;
    }
    _updateTray();
    await _updateTaskbarEntry(runtime.downloaderConfig.extra);
  }

  void _scheduleInitialUpdateCheck() {
    if (_updateInitialized) return;
    _updateInitialized = true;
    Timer.run(() => unawaited(_initCheckUpdate()));
  }

  Future<void> _start() async {
    _started = true;
    final extra = ref.read(appRuntimeControllerProvider).value!.downloaderConfig.extra;
    _wasMaximized = _window.isMaximized;
    _windowListener = _window.addListener(_onWindowEvent);
    WidgetsBinding.instance.addObserver(this);
    _updateTray();
    _initMainWindow(extra);
    if (!_trayAvailable) AppWindowBootstrap.showMainWindow();
    await AppWindowCapabilityHost.instance.start(LocalAppCapabilities.instance.registry);
    await _initHostRpc();
    unawaited(_initDesktopIntegrations());
    await _initLaunchAtStartup();
  }

  void _initMainWindow(ExtraConfig extra) {
    final options = ref.read(appStartupOptionsProvider);
    if (!AppWindowBootstrap.appliesStartupWindowMode) {
      AppWindowBootstrap.restoreMainWindowState(extra.windowState, hidden: options.hidden);
      return;
    }
    final mode = extra.resolveStartupWindowMode();
    _hideTaskbarEntry = _trayAvailable && mode == StartupWindowMode.tray;
    _window.isVisibleInTaskbar = !_hideTaskbarEntry;
    switch (options.windowAction(mode)) {
      case StartupWindowAction.show:
        AppWindowBootstrap.restoreMainWindowState(extra.windowState, hidden: true);
        AppWindowBootstrap.showMainWindow();
        if (extra.windowState.isMaximized) _window.maximize();
      case StartupWindowAction.minimize:
        // Apply saved geometry on restore, not while the window is minimized.
        _windowStateAwaitingRestore = extra.windowState;
        _window
          ..showInactive()
          ..minimize();
      case StartupWindowAction.hide:
        AppWindowBootstrap.restoreMainWindowState(extra.windowState, hidden: true);
        AppWindowBootstrap.maximizeOnFirstShow(extra.windowState);
    }
  }

  /// Applies a changed setting to the running app.
  Future<void> _updateTaskbarEntry(ExtraConfig extra) async {
    if (!AppWindowBootstrap.appliesStartupWindowMode) return;
    final hide = _trayAvailable && extra.resolveStartupWindowMode() == StartupWindowMode.tray;
    if (_hideTaskbarEntry == hide) return;
    _hideTaskbarEntry = hide;
    _window.isVisibleInTaskbar = !hide;
    // macOS hides the window while it changes the activation policy.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await _showMainWindow();
  }

  bool _updateTray() {
    if (!ref.mounted || _exiting || !_started || kIsWeb || !isDesktop) return false;
    final tray = _tray ??= AppTray(
      showMainWindow: _showMainWindow,
      openCreateTask: _openCreateTask,
      startAll: () => ref.read(gopeedServiceProvider).continueAllTasks(null),
      pauseAll: () => ref.read(gopeedServiceProvider).pauseAllTasks(null),
      openDownloadFolder: _openDownloadFolder,
      navigate: _go,
      exit: _exit,
    );
    final config = ref.read(appRuntimeControllerProvider).value?.downloaderConfig.extra.locale ?? '';
    return _trayAvailable = tray.update(config);
  }

  void _disposeTray() {
    _trayAvailable = false;
    _tray?.dispose();
    _tray = null;
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    _updateTray();
  }

  Future<void> _initHostRpc() async {
    final captureSession = ref.read(downloadProgressWindowControllerProvider.notifier).captureSession;
    await HostRpcService.instance.start(
      onShow: (route) async {
        if (route == null) return _showMainWindow();
        if (route != '/tasks') return _go(route);
        await _showMainWindow();
        await ref.read(appCapabilitiesProvider).navigation.showDownloadingTasks();
      },
      onCreate: (createTask, silent, panel) async {
        final pendingUpdate = ref.read(pendingUpdateTaskProvider);
        if (pendingUpdate != null && createTask.req != null) {
          ref
              .read(pendingUpdateRequestProvider.notifier)
              .set(PendingUpdateRequest(task: pendingUpdate, createTask: createTask));
          await _showMainWindow();
          return false;
        }
        final request = createTask.req;
        if (request != null) {
          request.labels = {...?request.labels, Request.browserCaptureLabel: captureSession};
        }
        if (silent) {
          await ref.read(gopeedServiceProvider).createTask(createTask);
          return false;
        }
        await AppRouter.openCreateTask(createTask: createTask, panel: panel);
        return true;
      },
      onForward: ({required path, required method, data, query}) {
        return api.forward(path, method: method, data: data, queryParameters: query);
      },
    );
  }

  Future<void> _initDesktopIntegrations() async {
    // Flatpak exports its desktop entry. Browser hosts and the native updater
    // need to run outside the application sandbox.
    if (Util.isFlatpak()) return;
    try {
      registerUrlScheme('gopeed');
      final runtime = ref.read(appRuntimeControllerProvider).value;
      if (runtime?.downloaderConfig.extra.defaultBtClient == true) {
        registerDefaultTorrentClient();
      }
    } catch (error, stackTrace) {
      logger.w('register scheme failed', error: error, stackTrace: stackTrace);
    }

    try {
      await installHost();
      for (final browser in Browser.values) {
        await installManifest(browser);
      }
    } catch (error, stackTrace) {
      logger.w('browser extension host integration failed', error: error, stackTrace: stackTrace);
    }

    try {
      await installUpdater();
    } catch (error, stackTrace) {
      // Native helper assets are generated by release builds, so their absence
      // in a source/debug bundle must not prevent the app from starting.
      logger.w('updater integration failed', error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _initLaunchAtStartup() async {
    if (!(Util.isWindows() || Util.isLinux()) || Util.isFlatpak()) return;
    final executable = Platform.resolvedExecutable;
    final startupPath = startupExecutablePath(executable, windows: Util.isWindows());
    void setup(String path) =>
        launchAtStartup.setup(appName: packageInfo.appName, appPath: path, args: const ['--hidden']);

    setup(startupPath);
    _launchAtStartup = await launchAtStartup.isEnabled();
    if (!_launchAtStartup && startupPath != executable) {
      // The plugin compares the exact command. Recognize old entries without rewriting them on startup.
      setup(executable);
      try {
        _launchAtStartup = await launchAtStartup.isEnabled();
      } finally {
        setup(startupPath);
      }
    }
  }

  Future<void> setLaunchAtStartup(bool enabled) async {
    if (Util.isFlatpak()) return;
    if (!Util.isWindows() && !Util.isLinux()) {
      return;
    }
    if (enabled) {
      await launchAtStartup.enable();
    } else {
      await launchAtStartup.disable();
    }
    _launchAtStartup = enabled;
    _emit();
  }

  Future<void> _initCheckUpdate() async {
    final runtime = ref.read(appRuntimeControllerProvider).value;
    if (runtime?.downloaderConfig.extra.notifyWhenNewVersion == false) return;
    await checkForUpdate();
  }

  Future<VersionInfo?> checkForUpdate() {
    return _checkUpdateFuture ??= _performUpdateCheck().whenComplete(() => _checkUpdateFuture = null);
  }

  Future<VersionInfo?> _performUpdateCheck() async {
    _updateStatus = AppUpdateStatus.checking;
    _updateError = null;
    _emit();
    try {
      _latestVersion = await checkUpdate();
      _updateStatus = _latestVersion == null ? AppUpdateStatus.upToDate : AppUpdateStatus.available;
      _emit();
      return _latestVersion;
    } catch (error, stackTrace) {
      _latestVersion = null;
      _updateStatus = AppUpdateStatus.failed;
      _updateError = error.toString();
      _emit();
      logger.w('check update failed', error: error, stackTrace: stackTrace);
      return null;
    }
  }

  Future<void> startUpdate(VersionInfo versionInfo, UpdateProgressCallback onProgress) async {
    await updateApp(versionInfo, service: ref.read(gopeedServiceProvider), onProgress: onProgress);
  }

  AppPlatformState _snapshot() => AppPlatformState(
    started: _started,
    launchAtStartup: _launchAtStartup,
    updateStatus: _updateStatus,
    latestVersion: _latestVersion,
    updateError: _updateError,
  );

  void _emit() {
    state = AsyncValue.data(_snapshot());
  }

  Future<void> _showMainWindow() async {
    AppWindowBootstrap.showMainWindow();
  }

  Future<void> _openDownloadFolder() async {
    final path = ref.read(appRuntimeControllerProvider).value?.downloaderConfig.downloadDir ?? '';
    try {
      if (path.isNotEmpty && await Directory(path).exists() && await FileExplorer.open(path)) return;
    } on FileSystemException catch (error, stackTrace) {
      logger.w('Cannot access download directory', error: error, stackTrace: stackTrace);
    }
    if (!ref.mounted) return;
    await _showMainWindow();
    final context = AppRouter.rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      final locale = context.l10n;
      showAppToast(
        context,
        path.isEmpty ? locale.downloadDirValid : locale.unableOpenPath(path),
        type: AppToastType.error,
      );
    }
  }

  Future<void> _openCreateTask() async {
    await _showMainWindow();
    await AppRouter.openCreateTask();
  }

  Future<void> _go(String route) async {
    final context = AppRouter.rootNavigatorKey.currentContext;
    await _showMainWindow();
    if (context != null && context.mounted) {
      context.go(route);
    }
  }

  void _removeWindowListener() {
    WidgetsBinding.instance.removeObserver(this);
    if (_windowListener != null) _window.removeListener(_windowListener!);
    _windowListener = null;
  }

  Future<void> _exit() async {
    if (_exiting) return;
    _exiting = true;
    _disposeTray();
    _removeWindowListener();
    try {
      await HostRpcService.instance.stop();
      await AppWindowCapabilityHost.instance.stop();
      await LibgopeedBoot.instance.stop();
    } catch (error, stackTrace) {
      logger.w('Shutdown failed', error: error, stackTrace: stackTrace);
    }
    await AppWindowBootstrap.exitApplication();
  }

  void _onWindowEvent(WindowEvent event) {
    if (_exiting || !ref.mounted || event.windowId != _window.id) return;
    switch (event) {
      case WindowCloseRequestedEvent(:final request):
        request.cancel();
        if (_trayAvailable) {
          _window.hide();
        } else {
          Timer.run(_exit);
        }
      case WindowFocusedEvent():
        if (_hideTaskbarEntry && _trayAvailable && _window.isVisibleInTaskbar) _window.isVisibleInTaskbar = false;
      case WindowMinimizedEvent():
        _wasMinimized = true;
        if (_trayAvailable && _hideTaskbarEntry && Util.isWindows()) _window.hide();
      case WindowMaximizedEvent():
        _wasMinimized = false;
        _saveMaximized(true);
      case WindowRestoredEvent():
        // Native restore covers both unminimize and unmaximize.
        if (!_wasMinimized && _wasMaximized && !_window.isMaximized) _saveMaximized(false);
        _wasMinimized = false;
        final state = _windowStateAwaitingRestore;
        _windowStateAwaitingRestore = null;
        if (state != null) AppWindowBootstrap.restoreMainWindowState(state, hidden: false);
      case WindowResizedEvent():
        _windowsResizeSave();
      default:
        break;
    }
  }

  void _saveMaximized(bool value) {
    if (_wasMaximized == value) return;
    _wasMaximized = value;
    unawaited(ref.read(appRuntimeControllerProvider.notifier).updateExtraConfig((extra) {
      extra.windowState.isMaximized = value;
    }));
  }
}
