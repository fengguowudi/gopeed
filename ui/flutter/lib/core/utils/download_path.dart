import 'package:path/path.dart' as path;

// The downloader may be on another OS. Preserve its separators, not the UI host's.
String joinDownloadPath(List<String> parts) {
  if (parts.isEmpty) return '';
  final style = parts.first.contains(r'\') || parts.first.startsWith('//') ? path.windows : path.posix;
  return style.joinAll(parts);
}
