import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/services/tmux/bell.dart';

void main() {
  test('same names resolve by ID even after renumbering', () {
    const data = "W @1 0 a ' \$x\nW @2 7 a ' \$x\nS \$0 work tree\n";
    final event = parseBellTarget(data, r'$0', '@2')!;
    expect(event.windowIndex, 7);
    expect(event.windowName, r"a ' $x");
    expect(event.sessionName, 'work tree');
    expect(parseBellTarget(data, r'$1', '@2'), isNull);
    expect(parseBellTarget(data, r'$0', '@3'), isNull);
  });

  test(
    'detached bell emits IDs only and EOF preserves existing hooks',
    () async {
      final dir = await Directory.systemTemp.createTemp('bell-test-');
      final env = {'TMUX_TMPDIR': dir.path, 'TMUX': ''};
      Future<String> tmux(List<String> args) async {
        final r = await Process.run('tmux', [
          '-f',
          '/dev/null',
          ...args,
        ], environment: env);
        expect(r.exitCode, 0, reason: r.stderr.toString());
        return r.stdout as String;
      }

      try {
        await tmux(['new-session', '-d', '-s', 'test', 'sleep 15']);
        await tmux(['set-hook', '-g', 'alert-bell[3]', 'display-message ok']);
        final before = await tmux(['show-hooks', '-g', 'alert-bell']);
        final process = await Process.start('bash', [
          '-c',
          bellScript('tmux'),
        ], environment: env);
        final lines = StreamIterator(
          process.stdout
              .transform(utf8.decoder)
              .transform(const LineSplitter()),
        );
        try {
          expect(await lines.moveNext(), isTrue);
          expect(lines.current, 'ready');
          await tmux([
            'new-window',
            '-d',
            '-t',
            'test',
            '-n',
            r"a ' $x",
            r'''printf 'noise\007'; sleep 4''',
          ]);
          expect(
            await lines.moveNext().timeout(const Duration(seconds: 3)),
            isTrue,
          );
          expect(lines.current, r'$0 @1');
        } finally {
          await process.stdin.close();
          await process.exitCode.timeout(const Duration(seconds: 3));
          await lines.cancel();
        }
        expect(await tmux(['show-hooks', '-g', 'alert-bell']), before);
      } finally {
        await Process.run('tmux', ['kill-server'], environment: env);
        await dir.delete(recursive: true);
      }
    },
    skip:
        !Platform.isLinux ||
        Process.runSync('sh', ['-c', 'command -v tmux']).exitCode != 0,
  );
}
