import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/key_provider.dart';
import 'package:flutter_muxpod/screens/keys/key_generate_screen.dart';
import 'package:flutter_muxpod/screens/keys/key_import_screen.dart';
import 'package:flutter_muxpod/screens/keys/keys_screen.dart';
import 'package:flutter_muxpod/services/keychain/secure_storage.dart';
import 'package:flutter_muxpod/services/keychain/ssh_key_service.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';
import 'package:flutter_muxpod/widgets/mux_switch.dart';
import 'package:flutter_muxpod/widgets/mux_text_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeEncryptedKeyService extends SshKeyService {
  _FakeEncryptedKeyService(this.parseCompleter);

  final Completer<SshKeyPair> parseCompleter;
  bool parseCalled = false;
  String? lastPassphrase;

  @override
  bool isEncrypted(String pemContent) => true;

  @override
  Future<SshKeyPair> parseFromPem(
    String pemContent, {
    String? passphrase,
    AppLocalizations? l10n,
  }) {
    parseCalled = true;
    lastPassphrase = passphrase;
    return parseCompleter.future;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues({});
  });

  Future<void> pumpKeysScreen(
    WidgetTester tester, {
    Size size = const Size(800, 600),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const KeysScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpWithKeyboard(
    WidgetTester tester,
    Widget screen,
    String buttonLabel,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(viewInsets: const EdgeInsets.only(bottom: 300)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.widgetWithText(MuxButton, buttonLabel);
    expect(button, findsOneWidget);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(844 - 300));
  }

  Future<void> pumpKeyImport(
    WidgetTester tester, {
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const KeyImportScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows damaged keys dialog when a damaged key exists', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'ssh_keys_meta': jsonEncode([
        {
          'id': 'k1',
          'name': 'damaged-key',
          'type': 'ed25519',
          'createdAt': '2026-01-01T00:00:00.000',
        },
      ]),
    });
    // 秘密鍵が保存されていない → 破損鍵として検出される
    SecureStorageService.setTestValues({});

    await pumpKeysScreen(tester);

    expect(find.byType(MuxSheet), findsOneWidget);
    expect(find.text('破損した鍵が見つかりました'), findsOneWidget);
    expect(find.text('damaged-key'), findsWidgets);
  });

  testWidgets('does not show damaged keys dialog when all keys are healthy', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'ssh_keys_meta': jsonEncode([
        {
          'id': 'k1',
          'name': 'healthy-key',
          'type': 'ed25519',
          'createdAt': '2026-01-01T00:00:00.000',
        },
      ]),
    });
    SecureStorageService.setTestValues({'privatekey_k1': 'PRIVATE_KEY'});

    await pumpKeysScreen(tester);

    expect(find.text('破損した鍵が見つかりました'), findsNothing);
  });

  testWidgets('deleting a damaged key from the dialog removes it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'ssh_keys_meta': jsonEncode([
        {
          'id': 'k1',
          'name': 'damaged-key',
          'type': 'ed25519',
          'createdAt': '2026-01-01T00:00:00.000',
        },
      ]),
    });
    SecureStorageService.setTestValues({});

    await pumpKeysScreen(tester);

    // 破損鍵を選択して削除
    final damagedSwitch = find.byType(MuxSwitch);
    expect(tester.widget<MuxSwitch>(damagedSwitch).value, isFalse);
    await tester.tap(damagedSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<MuxSwitch>(damagedSwitch).value, isTrue);
    await tester.tap(find.widgetWithText(MuxButton, '選択した鍵を削除'));
    await tester.pumpAndSettle();

    // モーダルが閉じ、一覧から削除される
    expect(find.byType(MuxSheet), findsNothing);
    expect(find.text('破損した鍵が見つかりました'), findsNothing);
    expect(find.text('damaged-key'), findsNothing);
    expect(SecureStorageService().getPrivateKey('k1'), completion(isNull));
  });

  testWidgets('empty state stays usable at 320px and 2x text scale', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues({});

    await pumpKeysScreen(tester, size: const Size(320, 568), textScale: 2.0);

    expect(tester.takeException(), isNull);
    expect(find.text('SSH 鍵がまだありません'), findsOneWidget);
    expect(find.widgetWithText(MuxButton, '鍵を追加'), findsOneWidget);
  });

  testWidgets('error state stays usable at 320px and 2x text scale', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'ssh_keys_meta': '{broken'});
    SecureStorageService.setTestValues({});

    await pumpKeysScreen(tester, size: const Size(320, 568), textScale: 2.0);

    expect(tester.takeException(), isNull);
    expect(find.textContaining('エラー:'), findsOneWidget);
    expect(find.widgetWithText(MuxButton, '再試行'), findsOneWidget);
  });

  testWidgets('import action stays above the keyboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpWithKeyboard(tester, const KeyImportScreen(), 'Import');
  });

  testWidgets('generate action stays above the keyboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpWithKeyboard(tester, const KeyGenerateScreen(), 'Generate');
  });

  testWidgets('encrypted key accepts whitespace-only passphrase as raw text', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues({});
    final parseCompleter = Completer<SshKeyPair>();
    final keyService = _FakeEncryptedKeyService(parseCompleter);

    await pumpKeyImport(
      tester,
      overrides: [sshKeyServiceProvider.overrideWithValue(keyService)],
    );

    final fakePem = [
      '-----BEGIN',
      'OPENSSH',
      'PRIVATE',
      'KEY-----',
      '',
      'ZmFrZQ==',
      '',
      '-----END',
      'OPENSSH',
      'PRIVATE',
      'KEY-----',
    ].join('\n');

    await tester.enterText(find.byType(TextField).at(0), 'encrypted-key');
    await tester.enterText(find.byType(TextField).at(1), fakePem);
    await tester.pump();

    final passphraseField = find.byWidgetPredicate(
      (widget) => widget is MuxTextField && widget.obscureText,
    );
    expect(passphraseField, findsOneWidget);
    await tester.ensureVisible(passphraseField);
    await tester.pump();
    await tester.enterText(passphraseField, '   ');
    await tester.pump();
    expect(
      find.text('Passphrase is required for encrypted keys'),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(MuxButton, 'Import'));
    await tester.pump();

    expect(keyService.parseCalled, isTrue);
    expect(keyService.lastPassphrase, '   ');
  });

  testWidgets('keeping a damaged key from the dialog leaves it in the list', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'ssh_keys_meta': jsonEncode([
        {
          'id': 'k1',
          'name': 'damaged-key',
          'type': 'ed25519',
          'createdAt': '2026-01-01T00:00:00.000',
        },
      ]),
    });
    SecureStorageService.setTestValues({});

    await pumpKeysScreen(tester);

    // そのままにする → モーダルが閉じ、鍵は一覧に残る
    await tester.tap(find.widgetWithText(MuxButton, 'そのままにする'));
    await tester.pumpAndSettle();

    expect(find.byType(MuxSheet), findsNothing);
    expect(find.text('破損した鍵が見つかりました'), findsNothing);
    expect(find.text('damaged-key'), findsWidgets);
  });
}
