import 'package:flutter/material.dart';
import 'package:flutter_muxpod/screens/terminal/terminal_overlays.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('latency indicator keeps its width as digits change', (
    tester,
  ) async {
    Future<double> widthFor(int latency) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: LatencyIndicator(latency: latency)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getSize(find.byType(LatencyIndicator)).width;
    }

    // The bundled font loads asynchronously and can swap in between two
    // pumps, so run one pass first to settle it.
    for (final latency in [42, 7, 420]) {
      await widthFor(latency);
    }

    final twoDigits = await widthFor(42);
    expect(await widthFor(7), twoDigits);
    expect(await widthFor(420), twoDigits);
    expect(await widthFor(4200), twoDigits);
  });
}
