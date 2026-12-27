import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_muxpod/screens/terminal/widgets/ansi_display_model.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/ansi_follow_target.dart';

const _rowHeight = 10.0;

/// A list of [rowCount] rows. The first [historyRows] rows are history, the
/// others are the pane. The first [textRows] rows of the list have text.
double _target({
  required int rowCount,
  int historyRows = 0,
  required int textRows,
  required int caretRow,
  required double viewportHeight,
}) {
  final contentHeight = rowCount * _rowHeight;
  return followTargetOffset(
    rowCount: rowCount,
    firstPaneRow: historyRows,
    caretRow: caretRow,
    isBlank: (row) => row >= textRows,
    rowHeight: _rowHeight,
    viewportHeight: viewportHeight,
    maxScrollExtent: contentHeight > viewportHeight
        ? contentHeight - viewportHeight
        : 0.0,
  );
}

void main() {
  group('followTargetOffset', () {
    test('is 0 for content shorter than the visible area', () {
      expect(
        _target(rowCount: 24, textRows: 24, caretRow: 23, viewportHeight: 400),
        0,
      );
    });

    test('is 0 for text in the upper rows that fits in the visible area', () {
      expect(
        _target(rowCount: 70, textRows: 28, caretRow: 27, viewportHeight: 340),
        0,
      );
    });

    test('puts the cursor row at the lower edge in a higher pane', () {
      expect(
        _target(rowCount: 70, textRows: 50, caretRow: 49, viewportHeight: 340),
        50 * _rowHeight - 340,
      );
    });

    test('is the maximum extent for a pane that is full', () {
      expect(
        _target(rowCount: 70, textRows: 70, caretRow: 69, viewportHeight: 340),
        70 * _rowHeight - 340,
      );
    });

    test('uses the last row with text below the cursor', () {
      expect(
        _target(rowCount: 70, textRows: 60, caretRow: 40, viewportHeight: 340),
        60 * _rowHeight - 340,
      );
    });

    test('uses the cursor row below the last text', () {
      expect(
        _target(rowCount: 70, textRows: 40, caretRow: 59, viewportHeight: 340),
        60 * _rowHeight - 340,
      );
    });

    test('starts at the first pane row for short text after a clear', () {
      expect(
        _target(
          rowCount: 190,
          historyRows: 120,
          textRows: 121,
          caretRow: 120,
          viewportHeight: 340,
        ),
        120 * _rowHeight,
      );
    });

    test('is the maximum extent if the complete pane fits', () {
      for (final textRows in [121, 190]) {
        expect(
          _target(
            rowCount: 190,
            historyRows: 120,
            textRows: textRows,
            caretRow: textRows - 1,
            viewportHeight: 720,
          ),
          190 * _rowHeight - 720,
        );
      }
    });

    test('goes below the first pane row for text that does not fit', () {
      expect(
        _target(
          rowCount: 190,
          historyRows: 120,
          textRows: 170,
          caretRow: 169,
          viewportHeight: 340,
        ),
        170 * _rowHeight - 340,
      );
    });

    test('follows the text without history rows', () {
      for (final (textRows, offset) in [(1, 0.0), (34, 0.0), (35, 10.0)]) {
        expect(
          _target(
            rowCount: 70,
            textRows: textRows,
            caretRow: textRows - 1,
            viewportHeight: 340,
          ),
          offset,
        );
      }
    });

    test('is 0 for an empty pane', () {
      expect(
        _target(rowCount: 70, textRows: 0, caretRow: 0, viewportHeight: 340),
        0,
      );
      expect(
        _target(rowCount: 70, textRows: 0, caretRow: -1, viewportHeight: 340),
        0,
      );
      expect(
        _target(rowCount: 0, textRows: 0, caretRow: 0, viewportHeight: 340),
        0,
      );
    });

    test('stays in the extent for a cursor row outside the list', () {
      expect(
        _target(rowCount: 70, textRows: 10, caretRow: 90, viewportHeight: 340),
        70 * _rowHeight - 340,
      );
    });
  });

  test('isBlankLine counts painted cells as content', () {
    final model = AnsiDisplayModel(
      foreground: Colors.white,
      background: Colors.black,
    );
    final lines = model.parsedLines(
      text: [
        'text',
        '',
        '   ',
        '\x1b[7m \x1b[0m',
        '\x1b[44m   \x1b[0m',
      ].join('\n'),
      fontSize: 10,
      fontFamily: 'monospace',
    );
    expect(lines.map(model.isBlankLine), [false, true, true, false, false]);
  });
}
