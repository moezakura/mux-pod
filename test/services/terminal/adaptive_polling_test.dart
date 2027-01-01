import 'package:flutter_muxpod/services/terminal/adaptive_polling.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AdaptivePollingInterval.calculateInterval', () {
    test('keeps 50ms for the first read after a change/input', () {
      expect(AdaptivePollingInterval.calculateInterval(0), 50);
    });

    test('backs off on the first three unchanged responses', () {
      expect(AdaptivePollingInterval.calculateInterval(1), 100);
      expect(AdaptivePollingInterval.calculateInterval(2), 150);
      expect(AdaptivePollingInterval.calculateInterval(3), 200);
    });

    test('ramps monotonically from 200ms to the 2s cap', () {
      expect(
        [
          for (var unchanged = 0; unchanged <= 15; unchanged++)
            AdaptivePollingInterval.calculateInterval(unchanged),
        ],
        [
          50,
          100,
          150,
          200,
          350,
          500,
          650,
          800,
          950,
          1100,
          1250,
          1400,
          1550,
          1700,
          1850,
          2000,
        ],
      );
    });

    test('stays capped at 2s after the low-frequency threshold', () {
      expect(AdaptivePollingInterval.calculateInterval(16), 2000);
      expect(AdaptivePollingInterval.calculateInterval(1000), 2000);
    });
  });
}
