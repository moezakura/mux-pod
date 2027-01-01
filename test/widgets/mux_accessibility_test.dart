import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_bottom_nav.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';
import 'package:flutter_muxpod/widgets/mux_key_row.dart';
import 'package:flutter_muxpod/widgets/mux_press.dart';
import 'package:flutter_muxpod/widgets/mux_row.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';
import 'package:flutter_muxpod/widgets/mux_switch.dart';
import 'package:flutter_muxpod/widgets/mux_text_field.dart';
import 'package:flutter_muxpod/widgets/mux_toast.dart';
import 'package:flutter_muxpod/widgets/mux_top_bar.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop() {}

Widget _wrap(Widget child, {bool reduceMotion = false, Size? size}) =>
    MaterialApp(
      theme: ThemeData(extensions: const [MuxTokens.dark]),
      builder: (context, appChild) {
        var data = MediaQuery.of(context);
        if (reduceMotion) {
          data = data.copyWith(disableAnimations: true);
        }
        return MediaQuery(data: data, child: appChild!);
      },
      home: Scaffold(
        body: Center(
          child: SizedBox(width: size?.width ?? 360, child: child),
        ),
      ),
    );

void _installHapticRecorder(List<MethodCall> calls) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    calls.add(call);
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
}

void main() {
  group('icon buttons', () {
    testWidgets('MuxIconButton is 44x44 and exposes tooltip label and state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        var taps = 0;
        await tester.pumpWidget(
          _wrap(
            MuxIconButton(
              icon: Icons.add,
              tooltip: 'Add server',
              onPressed: () => taps++,
            ),
          ),
        );

        final size = tester.getSize(find.byType(MuxIconButton));
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
        expect(find.byTooltip('Add server'), findsOneWidget);
        expect(
          tester.getSemantics(find.byType(MuxIconButton)),
          isSemantics(
            label: 'Add server',
            isButton: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        await tester.tap(find.byType(MuxIconButton));
        await tester.pump();
        expect(taps, 1);

        await tester.pumpWidget(
          _wrap(const MuxIconButton(icon: Icons.add, tooltip: 'Add server')),
        );
        expect(
          tester.getSemantics(find.byType(MuxIconButton)),
          isSemantics(
            label: 'Add server',
            isButton: true,
            isEnabled: false,
            hasTapAction: false,
          ),
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('top bar actions and back button keep 44px targets', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [MuxTokens.dark]),
            home: Material(
              child: Align(
                alignment: Alignment.topCenter,
                child: MuxTopBar(
                  title: 'Servers',
                  leading: MuxTopBarBackButton(label: 'Home', onPressed: _noop),
                  actions: [
                    MuxIconButton(
                      icon: Icons.add,
                      tooltip: 'New server',
                      onPressed: _noop,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final action = tester.getSize(find.byType(MuxIconButton));
        expect(action.width, greaterThanOrEqualTo(44));
        expect(action.height, greaterThanOrEqualTo(44));

        final back = find.byType(MuxTopBarBackButton);
        final backSize = tester.getSize(back);
        expect(backSize.width, greaterThanOrEqualTo(44));
        expect(backSize.height, greaterThanOrEqualTo(44));
        expect(find.byTooltip('Back'), findsOneWidget);
        expect(
          tester.getSemantics(back),
          isSemantics(label: 'Back', isButton: true, hasTapAction: true),
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('MuxButton drops press fade and dip under reduce motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Align(
            alignment: Alignment.center,
            child: MuxButton(label: 'Save', onPressed: _noop),
          ),
          reduceMotion: true,
        ),
      );
      final button = find.byType(MuxButton);
      AnimatedContainer surface() => tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: button,
              matching: find.byType(AnimatedContainer),
            ),
          )
          .firstWhere((c) => c.constraints != null);

      final down = await tester.startGesture(tester.getCenter(button));
      await tester.pump();
      expect(surface().duration, Duration.zero);
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
        Duration.zero,
      );
      await down.up();
      await tester.pump();
      expect(surface().duration, Duration.zero);
    });
  });

  group('MuxRow accessibility', () {
    testWidgets('clamps touch height to 44 and announces subtitle + state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrap(
            MuxRow(
              title: 'Work',
              subtitle: '3 sessions',
              selected: true,
              minHeight: 24,
              onTap: _noop,
            ),
          ),
        );

        expect(
          tester.getSize(find.byType(MuxRow)).height,
          greaterThanOrEqualTo(44),
        );
        expect(
          tester.getSemantics(find.byType(MuxRow)),
          isSemantics(
            label: 'Work, 3 sessions',
            isSelected: true,
            isButton: true,
            hasTapAction: true,
          ),
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('non-tappable row keeps trailing switch semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrap(
            MuxRow(
              title: 'Wi-Fi only',
              trailing: MuxSwitch(
                value: true,
                semanticLabel: 'Wi-Fi only',
                onChanged: (_) {},
              ),
            ),
          ),
        );

        expect(
          tester.getSemantics(find.byType(MuxSwitch)),
          isSemantics(
            label: 'Wi-Fi only',
            isToggled: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      } finally {
        handle.dispose();
      }
    });
  });

  group('MuxKeyCap accessibility and motion', () {
    testWidgets('active latch exposes selected semantics without haptics', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      _installHapticRecorder(calls);
      final handle = tester.ensureSemantics();
      try {
        var taps = 0;
        await tester.pumpWidget(
          _wrap(
            MuxKeyRow(
              children: [
                MuxKeyCap(label: 'CTRL', active: true, onTap: () => taps++),
              ],
            ),
          ),
        );

        final cap = find.byType(MuxKeyCap);
        final size = tester.getSize(cap);
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, 40);
        expect(
          tester.getSemantics(cap),
          isSemantics(
            label: 'CTRL',
            isButton: true,
            isSelected: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );

        await tester.tap(cap);
        await tester.pump();
        expect(taps, 1);
        expect(
          calls.where((call) => call.method == 'HapticFeedback.vibrate'),
          isEmpty,
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
      'cap press tint drops animation durations under reduce motion',
      (tester) async {
        await tester.pumpWidget(
          _wrap(MuxKeyCap(label: 'ESC', onTap: _noop), reduceMotion: true),
        );
        final cap = find.byType(MuxKeyCap);
        AnimatedContainer animated() => tester.widget<AnimatedContainer>(
          find.descendant(of: cap, matching: find.byType(AnimatedContainer)),
        );

        final down = await tester.startGesture(tester.getCenter(cap));
        await tester.pump();
        expect(animated().duration, Duration.zero);
        await down.up();
        await tester.pump();
        expect(animated().duration, Duration.zero);
      },
    );
  });

  group('MuxSheet accessibility and motion', () {
    Future<BuildContext> pumpHost(
      WidgetTester tester, {
      bool reduceMotion = false,
      FocusNode? triggerFocus,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      late BuildContext captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [MuxTokens.dark]),
          builder: (context, appChild) {
            final data = reduceMotion
                ? MediaQuery.of(context).copyWith(disableAnimations: true)
                : MediaQuery.of(context);
            return MediaQuery(data: data, child: appChild!);
          },
          home: Builder(
            builder: (context) {
              captured = context;
              return Scaffold(
                body: Center(
                  child: TextButton(
                    focusNode: triggerFocus,
                    onPressed: _noop,
                    child: const Text('Launch'),
                  ),
                ),
              );
            },
          ),
        ),
      );
      return captured;
    }

    testWidgets('traps focus, labels the grabber and pops pages on Escape', (
      tester,
    ) async {
      final context = await pumpHost(tester);
      final handle = tester.ensureSemantics();
      try {
        late MuxSheetController controller;
        showMuxSheet<void>(
          context,
          builder: (sheetContext, c) {
            controller = c;
            return MuxSheet(
              title: 'Menu',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(onPressed: _noop, child: const Text('First')),
                  TextButton(onPressed: _noop, child: const Text('Second')),
                ],
              ),
            );
          },
        );
        await tester.pumpAndSettle();

        final sheetLabel = MaterialLocalizations.of(context).bottomSheetLabel;
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(sheetLabel))),
          findsWidgets,
        );

        for (var i = 0; i < 4; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
        }
        final focused = FocusManager.instance.primaryFocus;
        expect(focused, isNotNull);
        expect(
          focused!.context?.findAncestorWidgetOfExactType<MuxSheet>(),
          isNotNull,
        );

        controller.pushPage(
          MuxSheetPage(
            title: 'Child',
            builder: (_) => const Text('Child body'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Child body'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Child body'), findsNothing);
        expect(find.text('Menu'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Menu'), findsNothing);
      } finally {
        handle.dispose();
      }
    });

    testWidgets('restores focus to the trigger after close', (tester) async {
      final triggerFocus = FocusNode();
      addTearDown(triggerFocus.dispose);
      final context = await pumpHost(tester, triggerFocus: triggerFocus);
      triggerFocus.requestFocus();
      await tester.pump();
      expect(triggerFocus.hasFocus, isTrue);

      late MuxSheetController controller;
      showMuxSheet<void>(
        context,
        builder: (_, c) {
          controller = c;
          return MuxSheet(
            title: 'Menu',
            child: TextButton(onPressed: _noop, child: const Text('First')),
          );
        },
      );
      await tester.pumpAndSettle();
      expect(triggerFocus.hasFocus, isFalse);
      controller.close();
      await tester.pumpAndSettle();
      expect(triggerFocus.hasFocus, isTrue);
    });

    testWidgets('reduced motion removes slide travel and page animation', (
      tester,
    ) async {
      final context = await pumpHost(tester, reduceMotion: true);
      late MuxSheetController controller;
      showMuxSheet<void>(
        context,
        builder: (_, c) {
          controller = c;
          return MuxSheet(
            title: 'Menu',
            child: const SizedBox(height: 44, child: Text('Body')),
          );
        },
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.ancestor(
          of: find.byType(MuxSheet),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
      expect(
        find.ancestor(
          of: find.byType(MuxSheet),
          matching: find.byType(FadeTransition),
        ),
        findsWidgets,
      );
      controller.pushPage(
        MuxSheetPage(title: 'Child', builder: (_) => const Text('Child body')),
      );
      await tester.pump();
      for (final switcher in tester.widgetList<AnimatedSwitcher>(
        find.byType(AnimatedSwitcher),
      )) {
        expect(switcher.duration, Duration.zero);
        expect(switcher.reverseDuration, Duration.zero);
      }
    });
  });

  group('fields, toasts and navigation', () {
    testWidgets('MuxTextField exposes its label and error semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrap(
            const MuxTextField(
              label: 'Host',
              hintText: 'example.com',
              errorText: 'Required',
            ),
          ),
        );

        final fieldSemantics = tester.getSemantics(find.byType(TextField));
        expect(fieldSemantics.label, contains('Host'));
        expect(find.bySemanticsLabel(RegExp('Required')), findsWidgets);
      } finally {
        handle.dispose();
      }
    });

    testWidgets('toast action keeps a 44px target and button semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrap(
            MuxToast(message: 'Deleted', actionLabel: 'Undo', onAction: _noop),
          ),
        );

        final action = find.descendant(
          of: find.byType(MuxToast),
          matching: find.byType(MuxPress),
        );
        final size = tester.getSize(action);
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
        final semantics = tester.getSemantics(action);
        expect(semantics.label, contains('Undo'));
        expect(semantics, isSemantics(isButton: true, hasTapAction: true));
      } finally {
        handle.dispose();
      }
    });

    testWidgets('bottom nav destinations keep 44px+ targets', (tester) async {
      await tester.pumpWidget(
        _wrap(
          MuxBottomNav(
            currentIndex: 0,
            onSelected: (_) {},
            destinations: const [
              MuxNavDestination(icon: Icons.terminal, label: 'Terminal'),
              MuxNavDestination(icon: Icons.dns, label: 'Servers'),
            ],
          ),
        ),
      );
      for (final press in tester.widgetList(
        find.descendant(
          of: find.byType(MuxBottomNav),
          matching: find.byType(MuxPress),
        ),
      )) {
        expect(press, isNotNull);
      }
      final widths = tester
          .widgetList(
            find.descendant(
              of: find.byType(MuxBottomNav),
              matching: find.byType(MuxPress),
            ),
          )
          .length;
      expect(widths, 2);
      final size = tester.getSize(find.byType(MuxPress).first);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
    });
  });
}
