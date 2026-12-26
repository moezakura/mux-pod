import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpMuxSheetOpen(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump();
}

Future<void> pumpMuxSheetClosed(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> pumpCloseThenOpen(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump();
}

Future<void> openPaneTabSheet(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_horiz));
  await pumpMuxSheetOpen(tester);
}

Future<void> openSessionSelectorViaPaneTabSheet(WidgetTester tester) async {
  await openPaneTabSheet(tester);
  final row = find.text('Select Session');
  await tester.ensureVisible(row);
  await tester.pump();
  await tester.tap(row);
  await pumpCloseThenOpen(tester);
}
