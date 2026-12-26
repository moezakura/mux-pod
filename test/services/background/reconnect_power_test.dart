import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/providers/ssh_reconnect_policy.dart';
import 'package:flutter_muxpod/providers/ssh_state.dart';
import 'package:flutter_muxpod/services/network/network_monitor.dart';
import 'package:flutter_muxpod/services/background/power_policy.dart';

void main() {
  test(
    'foreground network loss keeps retry paused until one online event',
    () async {
      var state = const SshState();
      var attempts = 0;
      final policy = SshReconnectPolicy(
        reconnectAction: () async {
          attempts++;
          return true;
        },
        hasLastConnection: () => true,
        getState: () => state,
        updateState: (update) => state = update(state),
      );
      final network = StreamController<NetworkStatus>(sync: true);
      policy.startNetworkMonitoring(network.stream);
      final pending = policy.reconnect();
      network.add(NetworkStatus.offline);
      final decision = decidePower(
        foreground: true,
        online: false,
        connectedOrConnecting: true,
        transferring: false,
        mode: BackgroundMode.powerSaving,
        network: NetworkKind.unknown,
        backgroundElapsed: Duration.zero,
      );
      policy.setEnabled(decision.maintainConnection);
      expect(await pending, false);
      expect(state.isWaitingForNetwork, true);
      expect(decision.probe, false);
      expect(decision.holdCpu, false);
      expect(attempts, 0);
      network.add(NetworkStatus.online);
      network.add(NetworkStatus.online);
      expect(attempts, 1);
      expect(state.isWaitingForNetwork, false);
      policy.stop();
      await network.close();
    },
  );
  test(
    'power pause completes cancelled wait and blocks online retry',
    () async {
      var state = const SshState();
      var attempts = 0;
      final policy = SshReconnectPolicy(
        reconnectAction: () async {
          attempts++;
          return true;
        },
        hasLastConnection: () => true,
        getState: () => state,
        updateState: (update) => state = update(state),
      );
      final network = StreamController<NetworkStatus>();
      policy.startNetworkMonitoring(network.stream);
      final pending = policy.reconnect();
      policy.setEnabled(false);
      expect(await pending, false);
      network.add(NetworkStatus.offline);
      await Future<void>.delayed(Duration.zero);
      network.add(NetworkStatus.online);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(attempts, 0);
      expect(await policy.reconnectNow(), false);
      expect(state.isWaitingForNetwork, false);
      policy.setEnabled(true);
      expect(await policy.reconnectNow(), true);
      expect(attempts, 1);
      policy.stop();
      await network.close();
    },
  );
}
