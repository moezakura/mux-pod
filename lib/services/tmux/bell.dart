import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../command/command_request.dart';
import '../ssh/ssh_client.dart';
import 'ssh_tmux_command_executor.dart';
import 'tmux_executable_resolver.dart';

typedef BellTarget = ({String sessionId, String windowId});

class BellEvent {
  const BellEvent({
    required this.sessionId,
    required this.windowId,
    required this.sessionName,
    required this.windowName,
    required this.windowIndex,
  });
  final String sessionId, windowId, sessionName, windowName;
  final int windowIndex;
}

final _ids = RegExp(r'^(\$[0-9]+) (@[0-9]+)$');

Future<String> _query(SshClient client, String command) async {
  final result = await client.tmuxExecutor.execute(
    CommandRequest(
      command: command,
      transport: CommandTransportPreference.ephemeralOnly,
      output: CommandOutputRequirement.separatedOutput,
      timeout: const Duration(seconds: 5),
    ),
  );
  return result.primaryOutput;
}

Stream<BellEvent> watchBells(
  SshClient client, {
  void Function()? onReady,
}) async* {
  await _query(client, 'tmux -V');
  final script = bellScript(
    client.tmuxExecutor.tmuxPath ?? client.userExecutablePath ?? 'tmux',
  );
  var ready = false;
  final lines = client
      .watchCommand('bash -c ${TmuxExecutableResolver.shQuote(script)}')
      .cast<List<int>>()
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  yield* lines
      .asyncMap<BellEvent?>((line) async {
        if (line == 'ready') {
          ready = true;
          onReady?.call();
          return null;
        }
        final match = _ids.firstMatch(line);
        if (match == null) return null;
        return resolveBell(client, match[1]!, match[2]!);
      })
      .where((e) => e != null)
      .cast<BellEvent>();
  if (!ready && client.isConnected) {
    throw StateError('Could not register alert-bell');
  }
}

Future<BellEvent?> resolveBell(
  SshClient client,
  String sessionId,
  String windowId,
) async {
  if (!_ids.hasMatch('$sessionId $windowId')) return null;
  final session = TmuxExecutableResolver.shQuote(sessionId);
  final data = await _query(
    client,
    "tmux list-windows -t $session -F 'W #{window_id} #{window_index} #{window_name}'; "
    "tmux display-message -p -t $session -F 'S #{session_id} #{session_name}'",
  );
  return parseBellTarget(data, sessionId, windowId);
}

BellEvent? parseBellTarget(String data, String sessionId, String windowId) {
  final window = 'W $windowId ';
  final session = 'S $sessionId ';
  String? name, title;
  int? index;
  for (final line in const LineSplitter().convert(data)) {
    if (line.startsWith(session)) name = line.substring(session.length);
    if (!line.startsWith(window)) continue;
    final end = line.indexOf(' ', window.length);
    if (end < 0) continue;
    index = int.tryParse(line.substring(window.length, end));
    title = line.substring(end + 1);
  }
  if (name == null || title == null || index == null) return null;
  return BellEvent(
    sessionId: sessionId,
    windowId: windowId,
    sessionName: name,
    windowName: title,
    windowIndex: index,
  );
}

String bellScript(String binary) {
  final key = Random.secure().nextInt(1000000000) + 100000000;
  return 'bin=${TmuxExecutableResolver.shQuote(binary)}\nkey=$key\n'
      r'''
set -eu
umask 077
dir=$(mktemp -d /tmp/muxpod-bell.XXXXXXXXXX)
fifo="$dir/events"
cleanup() {
  trap - EXIT HUP INT TERM
  if [ -n "${registered:-}" ]; then
    "$bin" set-hook -gu "alert-bell[$key]" 2>/dev/null || :
  fi
  if [ -n "${reader:-}" ]; then kill "$reader" 2>/dev/null || :; fi
  rm -f "$fifo"
  rmdir "$dir"
}
trap cleanup EXIT
trap 'exit' HUP INT TERM
mkfifo "$fifo"
exec 3<>"$fifo"
hooks=$("$bin" show-hooks -g alert-bell)
case "$hooks" in *"alert-bell[$key]"*) exit 1;; esac
hook="run-shell -b \"printf '%s %s\\\\n' '#{hook_session}' '#{hook_window}' >> '$fifo'\""
"$bin" set-hook -g "alert-bell[$key]" "$hook"
registered=1
printf 'ready\n'
cat <&3 &
reader=$!
# SSH stdin closes even if no more bells arrive.
read -r _ || :
''';
}
