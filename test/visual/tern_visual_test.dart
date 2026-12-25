import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/settings_provider.dart';
import 'package:flutter_muxpod/screens/settings/settings_screen.dart';
import 'package:flutter_muxpod/theme/app_theme.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';
import 'package:flutter_muxpod/widgets/mux_key_row.dart';
import 'package:flutter_muxpod/widgets/mux_row.dart';
import 'package:flutter_muxpod/widgets/mux_top_bar.dart';

import '../helpers/fake_settings_notifier.dart';

const _goldenKey = Key('tern-visual-golden');

Future<void> _loadFont(String family, String asset) async {
  final loader = FontLoader(family)..addFont(rootBundle.load(asset));
  await loader.load();
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Widget _materialApp({
  required ThemeData theme,
  required Widget home,
  Widget Function(BuildContext, Widget?)? builder,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: builder,
    home: RepaintBoundary(key: _goldenKey, child: home),
  );
}

Future<void> _pumpSettings(
  WidgetTester tester, {
  required Size size,
  required ThemeData theme,
}) async {
  _setViewport(tester, size);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsProvider.overrideWith(
          () => FakeSettingsNotifier(settings: const AppSettings()),
        ),
      ],
      child: _materialApp(theme: theme, home: const SettingsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _terminalKeyboardShell(MuxTokens tokens) {
  final mono = TextStyle(
    fontFamily: 'HackGenConsole',
    fontSize: 12.5,
    height: 1.35,
    color: tokens.t1,
  );
  final monoMeta = mono.copyWith(color: tokens.t3);
  final monoDim = mono.copyWith(color: tokens.t2);

  final terminalLines = <Widget>[
    Text(r'$ ssh dev@homeserver', style: monoMeta),
    Text(
      r'Last login: Fri Dec 25 09:41:07 2026 from 192.168.1.24',
      style: monoMeta,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    const SizedBox(height: 4),
    Text(r'dev@homeserver ~ $ tmux attach -t work', style: mono),
    Text('attached to work (3 panes)', style: monoDim),
    const SizedBox(height: 4),
    Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      color: tokens.accentTint,
      child: Text(r'  git status --short', style: mono),
    ),
    Text(
      ' M lib/theme/mux_tokens.dart',
      style: mono.copyWith(color: tokens.warnInk),
    ),
    Text('?? test/visual/goldens/', style: mono.copyWith(color: tokens.okInk)),
    const SizedBox(height: 4),
    Row(
      children: [
        Text(r'dev@homeserver ~ $ ', style: mono),
        Container(width: 7, height: 15, color: tokens.accent),
      ],
    ),
  ];

  final keyCaps = <Widget>[
    MuxKeyCap(label: 'esc', onTap: () {}),
    MuxKeyCap(label: 'tab', onTap: () {}),
    MuxKeyCap(label: 'ctrl', active: true, locked: true, onTap: () {}),
    MuxKeyCap(label: 'alt', onTap: () {}),
    MuxKeyCap(
      icon: Icons.keyboard_arrow_left,
      semanticLabel: 'Left',
      onTap: () {},
    ),
    MuxKeyCap(
      icon: Icons.keyboard_arrow_down,
      semanticLabel: 'Down',
      onTap: () {},
    ),
    MuxKeyCap(label: 'Paste', onTap: () {}),
    MuxKeyCap(label: 'Enter', onTap: () {}),
    MuxKeyCap(
      label: 'Hide',
      icon: Icons.keyboard_hide,
      minWidth: 56,
      onTap: () {},
    ),
  ];

  return Scaffold(
    resizeToAvoidBottomInset: false,
    backgroundColor: tokens.bg2,
    body: Column(
      children: [
        MuxTopBar(
          title: 'mysession',
          subtitle: 'shell · Pane 1',
          countBadge: '1/2',
          leading: const MuxTopBarBackButton(),
          actions: [
            MuxIconButton(
              icon: Icons.more_horiz,
              tooltip: 'More',
              onPressed: () {},
            ),
            MuxIconButton(
              icon: Icons.settings_outlined,
              tooltip: 'Settings',
              onPressed: () {},
            ),
          ],
          onTitleTap: () {},
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            color: tokens.bg2,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            alignment: Alignment.topLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: terminalLines,
            ),
          ),
        ),
        ColoredBox(
          color: tokens.bg6,
          child: MuxKeyRow(semanticLabel: 'Terminal keys', children: keyCaps),
        ),
      ],
    ),
  );
}

Future<void> _pumpTerminalKeyboard(
  WidgetTester tester, {
  required ThemeData theme,
  required MuxTokens tokens,
}) async {
  _setViewport(tester, const Size(390, 420));
  await tester.pumpWidget(
    _materialApp(
      theme: theme,
      home: _terminalKeyboardShell(tokens),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: const Size(390, 420),
            padding: const EdgeInsets.only(top: 24),
            viewPadding: const EdgeInsets.only(top: 24),
            viewInsets: const EdgeInsets.only(bottom: 300),
            disableAnimations: true,
          ),
          child: child!,
        );
      },
    ),
  );
  await tester.pumpAndSettle();
}

Finder _topBarSizedBox(double height) => find.descendant(
  of: find.byType(MuxTopBar),
  matching: find.byWidgetPredicate(
    (widget) => widget is SizedBox && widget.height == height,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
    await _loadFont('Geist', 'assets/fonts/Geist.ttf');
    await _loadFont(
      'HackGenConsole',
      'assets/fonts/HackGenConsole-Regular.ttf',
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final themes = <String, (ThemeData, MuxTokens)>{
    'light': (AppTheme.light, MuxTokens.light),
    'dark': (AppTheme.dark, MuxTokens.dark),
  };

  for (final entry in themes.entries) {
    final variant = entry.key;
    final theme = entry.value.$1;
    final tokens = entry.value.$2;

    testWidgets('SettingsScreen 390x844 $variant golden', (tester) async {
      await _pumpSettings(tester, size: const Size(390, 844), theme: theme);

      expect(tester.takeException(), isNull);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(MuxTopBar), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Display'), findsOneWidget);
      expect(find.text('Behavior'), findsOneWidget);
      expect(find.text('Connection & Transfer'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      expect(find.byType(MuxRow), findsNWidgets(4));

      final title = tester.widget<Text>(find.text('Settings'));
      expect(title.style!.color, tokens.textTitle.color);
      expect(title.style!.fontSize, tokens.textTitle.fontSize);
      expect(
        tester.widget<MuxTopBar>(find.byType(MuxTopBar)).preferredSize.height,
        MuxSizes.topBar,
      );
      expect(_topBarSizedBox(MuxSizes.topBar), findsOneWidget);

      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/settings_390x844_$variant.png'),
      );
    });

    testWidgets('Terminal keyboard shell 390x420 $variant golden', (
      tester,
    ) async {
      await _pumpTerminalKeyboard(tester, theme: theme, tokens: tokens);

      expect(tester.takeException(), isNull);
      expect(find.byType(MuxTopBar), findsOneWidget);
      expect(find.byType(MuxKeyRow), findsOneWidget);

      // Slim top bar: 44dp bar + 24dp top inset, subtitle/actions hidden.
      expect(_topBarSizedBox(MuxSizes.topBarSlim), findsOneWidget);
      expect(find.text('mysession'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('shell · Pane 1'), findsNothing);
      expect(find.byIcon(Icons.more_horiz), findsNothing);
      expect(find.byIcon(Icons.settings_outlined), findsNothing);
      expect(find.byType(MuxTopBarBackButton), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(MuxTopBar)).height, 44 + 24);

      // Key row is 48dp tall, every cap is 40dp tall and >=44dp wide.
      expect(tester.getSize(find.byType(MuxKeyRow)).height, MuxSizes.keyRow);
      final caps = find.byType(MuxKeyCap);
      expect(caps, findsNWidgets(9));
      for (var i = 0; i < 9; i++) {
        final capSize = tester.getSize(caps.at(i));
        expect(capSize.height, 40);
        expect(capSize.width, greaterThanOrEqualTo(44));
      }
      expect(find.text('esc'), findsOneWidget);
      expect(find.text('ctrl'), findsOneWidget);
      expect(find.text('Paste'), findsOneWidget);
      expect(find.text('Enter'), findsOneWidget);
      expect(find.text('Hide'), findsOneWidget);

      // Fixture text/theme tokens are actually rendered.
      final topBar = tester.widget<MuxTopBar>(find.byType(MuxTopBar));
      expect(topBar.title, 'mysession');
      expect(topBar.subtitle, 'shell · Pane 1');
      expect(topBar.countBadge, '1/2');
      expect(
        find.text(r'dev@homeserver ~ $ tmux attach -t work'),
        findsOneWidget,
      );
      final monoText = tester.widget<Text>(
        find.text(r'dev@homeserver ~ $ tmux attach -t work'),
      );
      expect(monoText.style!.fontFamily, 'HackGenConsole');
      expect(monoText.style!.color, tokens.t1);

      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/terminal_keyboard_390x420_$variant.png'),
      );
    });
  }
}
