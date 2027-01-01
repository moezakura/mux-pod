import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_segmented_control.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {double textScale = 1}) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  home: Scaffold(
    body: Center(
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child,
        ),
      ),
    ),
  ),
);

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('renders equal segments with selected plate and tone labels', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 320,
          child: MuxSegmentedControl(
            segments: [
              const MuxSegment(label: 'Password', selected: true, onTap: _noop),
              MuxSegment(label: 'Key', selected: false, onTap: () => taps++),
            ],
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(MuxSegmentedControl)).height, 44);
    final segments = tester
        .widgetList<AnimatedContainer>(
          find.descendant(
            of: find.byType(MuxSegmentedControl),
            matching: find.byType(AnimatedContainer),
          ),
        )
        .where((container) => container.child is Text)
        .toList();
    expect(segments, hasLength(2));
    final selectedDecoration = segments.first.decoration! as BoxDecoration;
    final unselectedDecoration = segments.last.decoration! as BoxDecoration;
    expect(selectedDecoration.color, tokens.fill3);
    expect(unselectedDecoration.color, Colors.transparent);
    expect(tester.widget<Text>(find.text('Password')).style!.color, tokens.t1);
    expect(tester.widget<Text>(find.text('Key')).style!.color, tokens.t2);

    await tester.tap(find.text('Key'));
    expect(taps, 1);
  });

  testWidgets('keeps scaled labels at 2x readable within 320px', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const SizedBox(
          width: 320,
          child: MuxSegmentedControl(
            segments: [
              MuxSegment(label: 'Original', selected: true, onTap: _noop),
              MuxSegment(label: 'Small', selected: false, onTap: _noop),
              MuxSegment(label: 'Medium', selected: false, onTap: _noop),
              MuxSegment(label: 'Large', selected: false, onTap: _noop),
            ],
          ),
        ),
        textScale: 2,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      find.descendant(
        of: find.byType(MuxSegmentedControl),
        matching: find.byType(FittedBox),
      ),
      findsNothing,
    );
    expect(tester.getSize(find.byType(MuxSegmentedControl)).height, 44);
    for (final label in ['Original', 'Small', 'Medium', 'Large']) {
      final text = tester.widget<Text>(find.text(label));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    }
  });
}

void _noop() {}
