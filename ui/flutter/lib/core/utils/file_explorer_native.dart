import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as path;

import '../../util/util.dart';

Future<bool> open(String filePath) async {
  try {
    final type = await FileSystemEntity.type(filePath);
    if (type != FileSystemEntityType.file && type != FileSystemEntityType.directory) return false;
    if (type == FileSystemEntityType.directory && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      return await _openDirectory(filePath);
    }
    if (Util.isFlatpak()) return await _openWithPortal(filePath);
    final result = await OpenFilex.open(filePath);
    return result.type == ResultType.done;
  } catch (_) {
    return false;
  }
}

Future<bool> reveal(String filePath) async {
  try {
    if (!(Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      return false;
    }

    if (await FileSystemEntity.isDirectory(filePath)) return await _openDirectory(filePath);

    final parentPath = path.dirname(filePath);
    if (!await FileSystemEntity.isDirectory(parentPath)) return false;
    return await _openDirectory(
      parentPath,
      highlightedFileName: await FileSystemEntity.isFile(filePath) ? path.basename(filePath) : null,
    );
  } catch (_) {
    return false;
  }
}

Future<bool> _openDirectory(String directory, {String? highlightedFileName}) async {
  final target = path.normalize(path.absolute(directory, highlightedFileName));
  final select = highlightedFileName != null;
  if (Platform.isWindows) {
    final explorer = path.join(Platform.environment['SystemRoot']!, 'explorer.exe');
    await Process.start(explorer, [if (select) '/select,', target], mode: ProcessStartMode.detached);
    return true;
  }
  if (Platform.isMacOS) {
    return (await Process.run('/usr/bin/open', [if (select) '-R', target])).exitCode == 0;
  }
  if (select && !Util.isFlatpak()) {
    try {
      final result = await Process.run('dbus-send', [
        '--session',
        '--print-reply',
        '--dest=org.freedesktop.FileManager1',
        '/org/freedesktop/FileManager1',
        'org.freedesktop.FileManager1.ShowItems',
        'array:string:${Uri.file(target).toString().replaceAll(',', '%2C')}',
        'string:',
      ]);
      if (result.exitCode == 0) return true;
    } on ProcessException {
      // Some desktop environments only provide xdg-open.
    }
  }
  return _openWithPortal(directory);
}

Future<bool> _openWithPortal(String localPath) async {
  final result = await Process.run('xdg-open', [path.absolute(localPath)]);
  return result.exitCode == 0;
}

Future<bool> openOrReveal(String filePath) async {
  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    return reveal(filePath);
  }
  return open(filePath);
}
