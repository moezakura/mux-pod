import 'dart:async';

import 'package:dartssh2/dartssh2.dart';

/// Attaches error handlers to dartssh2 close futures that its `void close()`
/// APIs discard (e.g. [SSHSession.close] calls `channel.close()` without
/// awaiting it). Without these handlers a reconnect during a dropped transport
/// leaks `SSHStateError(Transport is closed)` as an unhandled async error.
void closeSessionQuietly(SSHSession? session) {
  if (session == null) return;
  try {
    unawaited(session.channel.close().catchError((Object _) {}));
  } catch (_) {}
}

void closeSftpQuietly(SftpClient? client) {
  if (client == null) return;
  try {
    unawaited(client.close().catchError((Object _) {}));
  } catch (_) {}
}

void closeSocketQuietly(SSHSocket? socket) {
  if (socket == null) return;
  try {
    unawaited(socket.close().catchError((Object _) {}));
  } catch (_) {}
}

void closeClientQuietly(SSHClient? client) {
  if (client == null) return;
  try {
    client.close();
  } catch (_) {}
}
