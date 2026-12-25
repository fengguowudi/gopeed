typedef DownloadCommand = ({String url, String name, Map<String, String> headers});

final _executable = RegExp(r'^(curl|aria2c)(?:\.exe)?(?:\s|$)', caseSensitive: false);
final _continuation = RegExp(r'[\\^`]\r?\n');
final _headerName = RegExp(r"^[!#$%&'*+.^_`|~0-9a-zA-Z-]+$");

bool isDownloadCommand(String text) => _executable.hasMatch(text.trimLeft());

// Interpret one literal HTTP download. Never run a shell or load referenced files.
DownloadCommand? parseDownloadCommand(String text) {
  final input = text.trim();
  final executable = _executable.firstMatch(input);
  if (executable == null) return null;
  final curl = executable[1]!.toLowerCase() == 'curl';
  final args = _arguments(input.substring(executable.end).replaceAll(_continuation, ''));
  if (args == null) return null;
  final headers = <String, String>{};
  var url = '';
  var name = '';
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (curl &&
        const {'-L', '--location', '-O', '--remote-name', '-s', '-S', '--silent', '--show-error'}.contains(arg)) {
      continue;
    }
    if (!curl && const {'-c', '--continue', '--continue=true'}.contains(arg)) continue;
    if (!arg.startsWith('-')) {
      if (url.isNotEmpty) return null;
      url = arg;
      continue;
    }
    final separator = arg.startsWith('--') ? arg.indexOf('=') : -1;
    final option = separator < 0 ? arg : arg.substring(0, separator);
    if (separator < 0 && ++i >= args.length) return null;
    final value = separator < 0 ? args[i] : arg.substring(separator + 1);
    if (value.isEmpty) return null;
    switch (option) {
      case '-C' || '--continue-at':
        if (!curl || value != '-') return null;
      case '-X' || '--request':
        if (!curl || value.toUpperCase() != 'GET') return null;
      case '--url':
        if (!curl || url.isNotEmpty) return null;
        url = value;
      case '-o' || '--output' || '--out':
        if ((curl && option == '--out') || (!curl && option == '--output')) return null;
        if (const {'', '-', '.', '..'}.contains(value.trim()) || value.contains(RegExp(r'[\\/:*?"<>|\t]'))) {
          return null;
        }
        name = value;
      case '-b' || '--cookie':
        if (!curl || value.startsWith('@')) return null;
        headers['Cookie'] = value;
      case '-A' || '--user-agent':
        if (!curl && option == '-A') return null;
        headers['User-Agent'] = value;
      case '-e' || '--referer':
        if (!curl && option == '-e') return null;
        headers['Referer'] = value;
      case '-H' || '--header':
        if (!curl && option == '-H') return null;
        final colon = value.indexOf(':');
        if (colon <= 0) return null;
        final key = value.substring(0, colon).trim();
        final content = value.substring(colon + 1).trim();
        if (!_headerName.hasMatch(key) || content.isEmpty) return null;
        if (const {'range', 'content-length', 'transfer-encoding', 'host'}.contains(key.toLowerCase())) return null;
        headers[key] = content;
      default:
        return null;
    }
  }
  final uri = Uri.tryParse(url);
  if (uri == null || !{'http', 'https'}.contains(uri.scheme) || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    return null;
  }
  if (url.contains(RegExp(r'[\s\\]'))) return null;
  return (url: url, name: name, headers: headers);
}

List<String>? _arguments(String text) {
  final args = <String>[];
  final word = StringBuffer();
  var quote = '';
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if ((char.codeUnitAt(0) < 32 && char != '\t') || char.codeUnitAt(0) == 127) return null;
    if (char == r'\' && quote != "'" && i + 1 < text.length && const {'"', r'\', ' '}.contains(text[i + 1])) {
      word.write(text[++i]);
    } else if (quote.isNotEmpty) {
      if (char == quote) {
        quote = '';
      } else {
        word.write(char);
      }
    } else if (char == '"' || char == "'") {
      quote = char;
    } else if (char == ' ' || char == '\t') {
      if (word.isNotEmpty) args.add(word.toString());
      word.clear();
    } else {
      if (';|<>`'.contains(char)) return null;
      word.write(char);
    }
  }
  if (quote.isNotEmpty) return null;
  if (word.isNotEmpty) args.add(word.toString());
  return args;
}
