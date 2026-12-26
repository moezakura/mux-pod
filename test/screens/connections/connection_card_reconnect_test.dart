import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/active_session_provider.dart';
import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/screens/connections/connections_screen.dart';
import 'package:flutter_muxpod/services/backend/multiplexer_config.dart';
import 'package:flutter_muxpod/services/keychain/secure_storage.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart';

import '../../helpers/fake_ssh_client.dart';

class _StaticConnectionsNotifier extends ConnectionsNotifier {
  _StaticConnectionsNotifier(this.connection);

  final Connection connection;

  @override
  ConnectionsState build() => ConnectionsState(connections: [connection]);

  @override
  Future<void> updateLastConnected(String id) async {
    state = state.copyWith(
      connections: state.connections
          .map(
            (c) => c.id == id ? c.copyWith(lastConnectedAt: DateTime(2030)) : c,
          )
          .toList(),
    );
  }
}

class _EmptyActiveSessionsNotifier extends ActiveSessionsNotifier {
  @override
  ActiveSessionsState build() => const ActiveSessionsState();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues(const {});
    addTearDown(() => SecureStorageService.setTestValues(null));
  });

  testWidgets('expanded card clears a stale session error after reconnect', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final connection = Connection(
      id: 'conn-1',
      name: 'Test Server',
      host: 'localhost',
      username: 'tester',
      multiplexer: MultiplexerConfig.tmux(),
      createdAt: DateTime(2026),
    );
    final client = FakeSshClient();
    var failConnect = true;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectionsProvider.overrideWith(
            () => _StaticConnectionsNotifier(connection),
          ),
          activeSessionsProvider.overrideWith(_EmptyActiveSessionsNotifier.new),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConnectionsScreen(
            sshClientFactory: (_) async {
              if (failConnect) {
                throw SshConnectionError('Connection refused');
              }
              client.setConnected(SshConnectionState.connected);
              return client;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Test Server'));
    await tester.pumpAndSettle();
    expect(find.text('Connection refused'), findsOneWidget);
    expect(find.textContaining('SshConnectionError'), findsNothing);

    failConnect = false;
    client.execOutputs['list-sessions'] =
        'other\x1f1735689700\x1f0\x1f1\x1f\$1\x1e';
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ConnectionsScreen)),
    );
    await container
        .read(connectionsProvider.notifier)
        .updateLastConnected(connection.id);
    await tester.pumpAndSettle();

    expect(find.text('Connection refused'), findsNothing);
    expect(find.text('other'), findsOneWidget);
  });
}
