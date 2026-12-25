import 'package:flutter_test/flutter_test.dart';
import 'package:gopeed/features/tasks/application/download_command.dart';

void main() {
  test('aria2c imports quoted headers and preserves URL parameters', () {
    final command = parseDownloadCommand(
      'aria2c.exe "https://example.test/a?x=1&y=2" --header "X-Value: a:b" --header="Referer: https://example.test/"',
    )!;
    expect(command.url, 'https://example.test/a?x=1&y=2');
    expect(command.headers, {'X-Value': 'a:b', 'Referer': 'https://example.test/'});
  });

  test('curl handles line continuations and output names with spaces', () {
    for (final continuation in [r'\', '^', '`']) {
      final command = parseDownloadCommand(
        "curl -L -C - 'https://example.test/a' $continuation\r\n  -o 'a b.zip' -b 'lang=en' -H 'Accept: */*'",
      )!;
      expect(command.name, 'a b.zip');
      expect(command.headers, {'Cookie': 'lang=en', 'Accept': '*/*'});
    }
  });

  test('does not treat other input or ambiguous commands as downloads', () {
    for (final input in [
      'https://example.test/curl',
      'curl file:///a',
      'curl "https://example.test/a',
      'curl https://example.test/a -o ../a',
      'curl https://example.test/a -o "   "',
      'curl https://example.test/a -H "X: bad\x7f"',
      'curl https://example.test/a -H @file',
      'curl https://example.test/a --data @file',
      'curl https://example.test/a -b @file',
      'curl https://example.test/a -o',
      'curl https://example.test/a https://example.test/b',
      'curl https://example.test/a | other',
      'curl https://example.test/a\naria2c https://example.test/b',
      'aria2c https://example.test/a --header "X: a\r\nY: b"',
      'aria2c https://example.test/a --header "Range: bytes=1-2"',
    ]) {
      expect(parseDownloadCommand(input), isNull, reason: input);
    }
  });
}
