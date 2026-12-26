import 'package:window_manager/window_manager.dart';

Future<Window> windowForCurrentEngine() => throw UnsupportedError('No native window in a browser');

String? get currentOperatingSystemVersion => null;
