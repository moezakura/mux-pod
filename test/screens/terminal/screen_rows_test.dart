import 'package:flutter_muxpod/screens/terminal/session/screen_rows.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps only the rows on screen, including empty ones', () {
    expect(lastScreenRows('old1\nold2\na\n\nc\n', 4), 'a\n\nc\n');
    expect(lastScreenRows('old\n\n', 2), '\n');
    expect(lastScreenRows('\n\nz', 1), 'z');
  });

  test('leaves content that has no history alone', () {
    expect(lastScreenRows('a\nb', 2), 'a\nb');
    expect(lastScreenRows('a\nb', 5), 'a\nb');
    expect(lastScreenRows('', 3), '');
    expect(lastScreenRows('a\nb', 0), 'a\nb');
  });

  test('replays styles set in the dropped lines since the last reset', () {
    const content =
        '\x1b[31mred\n\x1b[0m\x1b[1mbold\n\x1b[32mgreen\nfirst\nsecond';

    expect(lastScreenRows(content, 2), '\x1b[0m\x1b[1m\x1b[32mfirst\nsecond');
  });
}
