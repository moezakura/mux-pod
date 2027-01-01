import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_motion_policy.dart';
import 'package:flutter_muxpod/widgets/mux_press.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop() {}

Widget _wrap(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  builder: (context, appChild) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: appChild!,
  ),
  home: Scaffold(body: Center(child: child)),
);

BoxDecoration _tint(WidgetTester tester) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byType(AnimatedContainer),
      matching: find.byType(Container),
    ),
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('press applies fill2 immediately and fades out over 300ms', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MuxPress(
          onTap: _noop,
          child: const SizedBox(width: 120, height: 44, child: Text('Tap')),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(MuxPress)),
    );
    await tester.pump();

    expect(_tint(tester).color, tokens.fill2);
    expect(_tint(tester).borderRadius, BorderRadius.circular(MuxRadii.rCtl));
    final downContainer = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect(downContainer.duration, Duration.zero);
    expect(downContainer.curve, MuxMotion.out);
    expect(find.byType(AnimatedScale), findsNothing);

    await gesture.up();
    await tester.pump();

    final upContainer = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect(upContainer.duration, MuxMotion.pressFade);
    expect(upContainer.curve, MuxMotion.out);

    await tester.pump(const Duration(milliseconds: 50));
    final midAlpha = _tint(tester).color!.a;
    expect(midAlpha, greaterThan(0));
    expect(midAlpha, lessThan(tokens.fill2.a));

    await tester.pump(const Duration(milliseconds: 260));
    expect(_tint(tester).color, Colors.transparent);
  });

  testWidgets('tap fires onTap and honours a custom borderRadius', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        MuxPress(
          borderRadius: 12,
          onTap: () => taps++,
          child: const SizedBox(width: 80, height: 44, child: Text('Tap')),
        ),
      ),
    );

    await tester.tap(find.byType(MuxPress));
    await tester.pumpAndSettle();

    expect(taps, 1);
    expect(_tint(tester).borderRadius, BorderRadius.circular(12));
    expect(_tint(tester).color, Colors.transparent);
  });

  testWidgets('dip scales to 0.97 over 100ms on press and back on release', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MuxPress(
          dip: true,
          onTap: _noop,
          child: const SizedBox(
            key: ValueKey('subject'),
            width: 120,
            height: 44,
            child: Text('Dip'),
          ),
        ),
      ),
    );

    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(
      tester.getRect(find.byKey(const ValueKey('subject'))).width,
      closeTo(120, 0.01),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(MuxPress)),
    );
    await tester.pump();

    final down = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(down.scale, 0.97);
    expect(down.duration, MuxMotion.buttonDip);
    expect(down.curve, MuxMotion.out);
    expect(_tint(tester).color, tokens.fill2);

    await tester.pump(MuxMotion.buttonDip);
    expect(
      tester.getRect(find.byKey(const ValueKey('subject'))).width,
      closeTo(120 * 0.97, 0.1),
    );

    await gesture.up();
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);

    await tester.pump(MuxMotion.buttonDip);
    expect(
      tester.getRect(find.byKey(const ValueKey('subject'))).width,
      closeTo(120, 0.1),
    );

    await tester.pumpAndSettle();
    expect(_tint(tester).color, Colors.transparent);
  });

  testWidgets('long press fires onLongPress with mediumImpact when haptic', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    var longPressed = 0;
    await tester.pumpWidget(
      _wrap(
        MuxPress(
          haptic: true,
          onLongPress: () => longPressed++,
          child: const SizedBox(width: 120, height: 44, child: Text('Hold')),
        ),
      ),
    );

    await tester.longPress(find.byType(MuxPress));
    await tester.pumpAndSettle();

    expect(longPressed, 1);
    expect(
      calls
          .where((call) => call.method == 'HapticFeedback.vibrate')
          .map((call) => call.arguments),
      ['HapticFeedbackType.mediumImpact'],
    );
    expect(_tint(tester).color, Colors.transparent);
  });

  testWidgets('long press without haptic does not vibrate', (tester) async {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    var longPressed = 0;
    await tester.pumpWidget(
      _wrap(
        MuxPress(
          onLongPress: () => longPressed++,
          child: const SizedBox(width: 120, height: 44, child: Text('Hold')),
        ),
      ),
    );

    await tester.longPress(find.byType(MuxPress));
    await tester.pumpAndSettle();

    expect(longPressed, 1);
    expect(
      calls.where((call) => call.method == 'HapticFeedback.vibrate'),
      isEmpty,
    );
  });

  testWidgets('ordinary tap never vibrates even when haptic is enabled', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      _wrap(
        MuxPress(
          haptic: true,
          onTap: _noop,
          child: const SizedBox(width: 120, height: 44, child: Text('Tap')),
        ),
      ),
    );

    await tester.tap(find.byType(MuxPress));
    await tester.pumpAndSettle();

    expect(
      calls.where((call) => call.method == 'HapticFeedback.vibrate'),
      isEmpty,
    );
  });

  testWidgets('disableAnimations drops durations and dip but keeps the tint', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MuxPress(
          dip: true,
          onTap: _noop,
          child: const SizedBox(
            key: ValueKey('subject'),
            width: 120,
            height: 44,
            child: Text('Reduced'),
          ),
        ),
        reduceMotion: true,
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(MuxPress)),
    );
    await tester.pump();

    expect(_tint(tester).color, tokens.fill2);
    expect(
      tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration,
      Duration.zero,
    );
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(
      tester.getRect(find.byKey(const ValueKey('subject'))).width,
      closeTo(120, 0.01),
    );

    await gesture.up();
    await tester.pump();

    expect(
      tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration,
      Duration.zero,
    );
    expect(_tint(tester).color, Colors.transparent);
  });

  testWidgets(
    'native power saving drops durations and dip but keeps the tint',
    (tester) async {
      const channel = MethodChannel('test/mux_motion_policy');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'shouldReduceMotion') return true;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final policy = MuxMotionPolicy(channel: channel, isAndroid: () => true);

      await tester.pumpWidget(
        _wrap(
          MuxPress(
            dip: true,
            motionPolicy: policy,
            onTap: _noop,
            child: const SizedBox(
              key: ValueKey('power-save'),
              width: 120,
              height: 44,
              child: Text('Save'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(policy.value, isTrue);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MuxPress)),
      );
      await tester.pump();

      expect(_tint(tester).color, tokens.fill2);
      expect(
        tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer))
            .duration,
        Duration.zero,
      );
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);

      await gesture.up();
      await tester.pump();
      expect(
        tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer))
            .duration,
        Duration.zero,
      );
      expect(_tint(tester).color, Colors.transparent);

      await tester.pumpWidget(const SizedBox());
      policy.dispose();
    },
  );

  testWidgets('tappable exposes a labelled button semantics node', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(
          MuxPress(
            semanticLabel: 'Open settings',
            onTap: _noop,
            child: const SizedBox(width: 44, height: 44),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(MuxPress)),
        matchesSemantics(
          label: 'Open settings',
          isButton: true,
          hasTapAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('non-tappable content adds no button semantics', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(const MuxPress(child: SizedBox(width: 44, height: 44))),
      );

      expect(
        find.descendant(
          of: find.byType(MuxPress),
          matching: find.byType(Semantics),
        ),
        findsNothing,
      );
    } finally {
      handle.dispose();
    }
  });
}
