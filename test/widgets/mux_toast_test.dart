import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_badge.dart';
import 'package:flutter_muxpod/widgets/mux_press.dart';
import 'package:flutter_muxpod/widgets/mux_toast.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop() {}

Widget _wrap(Widget child, {MuxTokens tokens = MuxTokens.dark}) => MaterialApp(
  theme: ThemeData(extensions: [tokens]),
  home: Scaffold(body: Center(child: child)),
);

Future<BuildContext> _pumpHost(WidgetTester tester) async {
  late BuildContext hostContext;
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: const [MuxTokens.dark]),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            hostContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );
  return hostContext;
}

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('renders message in t1 and optional icon in tone ink', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxToast(
          message: 'Connected',
          tone: MuxTone.ok,
          icon: Icons.check_circle_outline,
        ),
      ),
    );
    expect(tester.widget<Text>(find.text('Connected')).style!.color, tokens.t1);
    final okIcon = tester.widget<Icon>(find.byIcon(Icons.check_circle_outline));
    expect(okIcon.size, 16);
    expect(okIcon.color, tokens.toneInk(MuxTone.ok));

    await tester.pumpWidget(
      _wrap(
        const MuxToast(
          message: 'Careful',
          tone: MuxTone.warn,
          icon: Icons.warning_amber,
        ),
      ),
    );
    expect(
      tester.widget<Icon>(find.byIcon(Icons.warning_amber)).color,
      tokens.toneInk(MuxTone.warn),
    );

    await tester.pumpWidget(
      _wrap(
        const MuxToast(
          message: 'Failed',
          tone: MuxTone.bad,
          icon: Icons.error_outline,
        ),
      ),
    );
    expect(
      tester.widget<Icon>(find.byIcon(Icons.error_outline)).color,
      tokens.toneInk(MuxTone.bad),
    );

    await tester.pumpWidget(_wrap(const MuxToast(message: 'Quiet')));
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets(
    'action uses accent ink, exposes semantics and invokes the callback',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        var calls = 0;
        await tester.pumpWidget(
          _wrap(
            MuxToast(
              message: 'Deleted',
              actionLabel: 'Undo',
              onAction: () => calls++,
            ),
          ),
        );

        final actionText = tester.widget<Text>(find.text('Undo'));
        expect(actionText.style!.color, tokens.accentInk);
        expect(actionText.style!.fontWeight, FontWeight.w600);

        expect(
          tester.getSemantics(find.byType(MuxToast)),
          isSemantics(isLiveRegion: true),
        );
        final actionSemantics = tester.getSemantics(find.byType(MuxPress));
        expect(
          actionSemantics,
          isSemantics(isButton: true, hasTapAction: true),
        );
        expect(actionSemantics.label, contains('Undo'));

        await tester.tap(find.text('Undo'));
        await tester.pump();
        expect(calls, 1);
      } finally {
        handle.dispose();
      }
    },
  );

  testWidgets('showMuxToast renders a floating token-styled SnackBar', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    showMuxToast(
      context,
      message: 'Saved',
      tone: MuxTone.ok,
      icon: Icons.check,
      actionLabel: 'Undo',
      onAction: _noop,
    );
    await tester.pumpAndSettle();

    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.backgroundColor, Colors.transparent);
    expect(snackBar.elevation, 0);
    expect(snackBar.behavior, SnackBarBehavior.floating);
    expect(snackBar.duration, const Duration(seconds: 4));
    expect(snackBar.clipBehavior, Clip.antiAlias);
    expect(snackBar.margin, const EdgeInsets.fromLTRB(16, 0, 16, 16));
    expect(snackBar.padding, EdgeInsets.zero);
    final shape = snackBar.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(MuxRadii.rCard));

    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    final content = tester.widget<MuxToast>(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.byType(MuxToast),
      ),
    );
    expect(content.message, 'Saved');
    expect(find.text('Saved'), findsOneWidget);

    ScaffoldMessenger.of(context).clearSnackBars();
    await tester.pumpAndSettle();
  });

  testWidgets('showMuxToast action invokes callback and dismisses the toast', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    var calls = 0;
    showMuxToast(
      context,
      message: 'Deleted',
      actionLabel: 'Undo',
      onAction: () => calls++,
    );
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(calls, 1);

    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(MuxToast), findsNothing);
  });

  testWidgets('showMuxToast auto-dismisses after the default 4 seconds', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    showMuxToast(context, message: 'Saved');
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 3999));
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('showMuxToast honors a custom duration', (tester) async {
    final context = await _pumpHost(tester);
    showMuxToast(
      context,
      message: 'Short',
      duration: const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).duration,
      const Duration(seconds: 1),
    );

    await tester.pump(const Duration(milliseconds: 999));
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });
}
