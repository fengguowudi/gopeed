import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gopeed/core/window/app_window_bootstrap.dart';
import 'package:nativeapi/nativeapi.dart' as native;
import 'package:window_manager/window_manager.dart';

class FakeWindow extends Fake implements Window {
  FakeWindow({this.id = 1});

  static FakeWindow install() {
    final window = FakeWindow();
    AppWindowBootstrap.debugSetWindow(window);
    addTearDown(() => AppWindowBootstrap.debugSetWindow(null));
    return window;
  }

  @override
  final int id;
  final calls = <String>[];
  final _listeners = <int, FutureOr<void> Function(WindowEvent)>{};
  int _nextId = 0;
  @override
  ListenerId addListener(FutureOr<void> Function(WindowEvent) callback) {
    _listeners[++_nextId] = callback;
    return _nextId;
  }

  @override
  bool removeListener(ListenerId listenerId) => _listeners.remove(listenerId) != null;

  Future<void> emit(WindowEvent event) async {
    for (final listener in _listeners.values.toList()) {
      await listener(event);
    }
  }

  Rect frame = const Rect.fromLTWH(0, 0, 820, 620);
  ValueChanged<Rect>? onResize;
  VoidCallback? onClose;
  bool maximized = false;
  int maximizeQueries = 0;
  @override
  bool get isMaximized {
    maximizeQueries++;
    return maximized;
  }

  @override
  bool isFullScreen = false;
  @override
  bool isVisible = false;
  @override
  String title = '';
  @override
  bool hasShadow = false;
  @override
  bool isResizable = true;
  @override
  bool isAlwaysOnTop = false;
  @override
  set isMaximizable(bool value) => calls.add('isMaximizable=$value');
  @override
  set titleBarStyle(TitleBarStyle value) => calls.add('titleBarStyle=$value');
  @override
  set backgroundColor(native.Color value) => calls.add('backgroundColor');
  @override
  bool setFrameless(bool value) {
    calls.add('frameless=$value');
    return true;
  }

  @override
  native.Rectangle get bounds => frame.toNative();
  @override
  set bounds(native.Rectangle value) {
    frame = value.toRect();
    calls.add('setBounds');
    onResize?.call(frame);
  }

  @override
  void setSize(native.Size size, bool animate) => bounds = (frame.topLeft & size.toSize()).toNative();
  @override
  set position(native.Point value) => frame = value.toOffset() & frame.size;
  @override
  void center() => calls.add('center');
  @override
  void startDragging() => calls.add('startDragging');
  @override
  void focus() => calls.add('focus');
  @override
  void show() {
    calls.add('show');
    isVisible = true;
  }

  @override
  void minimize() => calls.add('minimize');
  @override
  void maximize() => calls.add('maximize');
  @override
  void unmaximize() => calls.add('unmaximize');
  @override
  bool close() {
    calls.add('close');
    isVisible = false;
    onClose?.call();
    return true;
  }
}
