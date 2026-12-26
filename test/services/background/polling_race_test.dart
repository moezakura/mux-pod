import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/screens/terminal/session/session_env.dart';
import 'package:flutter_muxpod/screens/terminal/session/session_runtime.dart';
import 'package:flutter_muxpod/services/tmux/kitty_stream.dart';

class _Input implements SessionInputPort {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Env implements SessionEnv {
  @override
  final input = _Input();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('idle control stream, burst during capture, fallback and pause', (
    tester,
  ) async {
    final runtime = SessionRuntimeController(_Env());
    final capture = Completer<void>();
    var polls = 0;
    var trees = 0;
    runtime.pollTick = () async {
      if (++polls == 2) await capture.future;
    };
    runtime.readTree = () async {
      trees++;
    };
    runtime.startPolling();
    runtime.startTreeRefresh();
    runtime.onControlEvent(TmuxControlEvent.attached);
    await tester.pump(const Duration(seconds: 1));
    final initialTrees = trees;
    await tester.pump(const Duration(seconds: 12));
    expect(polls, 1);
    expect(trees, initialTrees);
    for (var i = 0; i < 500; i++) {
      runtime.onControlEvent(TmuxControlEvent.output);
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(polls, 2);
    runtime.onControlEvent(TmuxControlEvent.output);
    await tester.pump(const Duration(seconds: 1));
    expect(polls, 2);
    capture.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(polls, 3);
    runtime.onControlEvent(TmuxControlEvent.tree);
    runtime.onControlEvent(TmuxControlEvent.tree);
    await tester.pump(const Duration(milliseconds: 250));
    expect(trees, initialTrees + 1);
    final before = polls;
    await tester.pump(const Duration(seconds: 30));
    expect(polls, before + 1);
    expect(trees, initialTrees + 2);
    runtime.onControlEvent(TmuxControlEvent.closed);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 100));
    expect(polls, greaterThan(before + 2));
    runtime.cancelPollTimers();
    runtime.onControlEvent(TmuxControlEvent.attached);
    runtime.onControlEvent(TmuxControlEvent.output);
    expect(runtime.pollTimer, isNull);
    expect(runtime.treeRefreshTimer, isNull);
    runtime.disposeViewNotifier();
    runtime.disposeLatencyNotifier();
  });
  testWidgets('a failed final capture retries even without further output', (
    tester,
  ) async {
    final runtime = SessionRuntimeController(_Env());
    var polls = 0;
    runtime.pollTick = () async {
      runtime.captureFailed = ++polls == 1;
    };
    runtime.onControlEvent(TmuxControlEvent.attached);
    runtime.startPolling();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(seconds: 2));
    expect(polls, 2);
    await tester.pump(const Duration(seconds: 5));
    expect(polls, 2);
    runtime.boostPolling();
    await tester.pump(const Duration(milliseconds: 50));
    expect(polls, 3);
    runtime.cancelPollTimers();
    runtime.disposeViewNotifier();
    runtime.disposeLatencyNotifier();
  });

  testWidgets('hidden tree changes wait for visibility and pending mutation', (
    tester,
  ) async {
    final runtime = SessionRuntimeController(_Env());
    final gate = Completer<void>();
    var reads = 0;
    runtime.readTree = () async {
      if (++reads == 1) await gate.future;
    };
    runtime.onControlEvent(TmuxControlEvent.attached);
    runtime.startPolling();
    runtime.pausePanePolling();
    runtime.onControlEvent(TmuxControlEvent.output);
    runtime.boostPolling();
    expect(runtime.pollTimer, isNull);
    final mutation = runtime.refreshSessionTree();
    runtime.isRouteVisible = false;
    runtime.cancelPollTimers();
    runtime.onControlEvent(TmuxControlEvent.tree);
    runtime.isRouteVisible = true;
    runtime.startTreeRefresh();
    await tester.pump(const Duration(milliseconds: 200));
    expect(reads, 1);
    gate.complete();
    await mutation;
    await tester.pump();
    expect(reads, 2);
    runtime.cancelPollTimers();
    runtime.disposeViewNotifier();
    runtime.disposeLatencyNotifier();
  });

  testWidgets('background during a pending poll cannot resurrect the timer', (
    tester,
  ) async {
    final runtime = SessionRuntimeController(_Env());
    final pending = Completer<void>();
    var polls = 0;
    runtime.pollTick = () {
      polls++;
      return pending.future;
    };
    runtime.startPolling();
    await tester.pump(const Duration(milliseconds: 100));
    expect(polls, 1);
    runtime.isInBackground = true;
    runtime.cancelPollTimers();
    pending.complete();
    await tester.pump();
    runtime.startPolling(); // resize/reconnect completion
    runtime.boostPolling();
    await tester.pump(const Duration(minutes: 1));
    expect(polls, 1);
    expect(runtime.pollTimer?.isActive ?? false, false);
    runtime.disposeViewNotifier();
    runtime.disposeLatencyNotifier();
  });

  testWidgets('old completion cannot replace the new foreground schedule', (
    tester,
  ) async {
    final runtime = SessionRuntimeController(_Env());
    final pending = Completer<void>();
    var polls = 0;
    runtime.pollTick = () async {
      polls++;
      if (polls == 1) await pending.future;
    };
    runtime.startPolling();
    await tester.pump(const Duration(milliseconds: 100));
    runtime.isInBackground = true;
    runtime.cancelPollTimers();
    runtime.isInBackground = false;
    runtime.startPolling();
    final newTimer = runtime.pollTimer;
    pending.complete();
    await tester.pump();
    expect(identical(runtime.pollTimer, newTimer), true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(polls, 2);
    runtime.suspendPolling();
    await tester.pump(const Duration(seconds: 10));
    expect(polls, 2);
    runtime.disposeViewNotifier();
    runtime.disposeLatencyNotifier();
  });
}
