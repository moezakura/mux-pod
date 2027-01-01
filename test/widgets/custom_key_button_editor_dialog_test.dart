import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/custom_key_button_dialog_open.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/services/custom_keys/custom_key_button.dart';
import 'package:flutter_muxpod/widgets/dialogs/custom_key_button_editor_dialog.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';

void main() {
  group('CustomKeyButtonEditorDialog', () {
    testWidgets(
      'step value field stays full-width and shows typed text at 2x text scale',
      (tester) async {
        // Regression: with a large system font scale the old single-row step
        // layout crushed the value field into a tiny square (dropdown + icons
        // grew and squeezed the Expanded field). The field must keep a usable
        // width so typed text is visible.
        await tester.binding.setSurfaceSize(const Size(411, 891));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(411, 891),
              devicePixelRatio: 1,
              textScaler: TextScaler.linear(2.0),
            ),
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      showMuxSheet<(String, List<CustomKeyStep>)>(
                        context,
                        builder: (context, controller) =>
                            CustomKeyButtonEditorDialog(
                              initialLabel: 'B',
                              initialSteps: const [
                                CustomKeyStep(
                                  type: CustomKeyStepType.text,
                                  value: '',
                                ),
                              ],
                            ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final field = find.byKey(const Key('step-value-0'));
        expect(field, findsOneWidget);
        // Full-width field, not a crushed square: wider than tall, and wide
        // enough to show typed text at 2x scale.
        final size = tester.getSize(field);
        expect(size.width, greaterThan(200));
        expect(size.width, greaterThan(size.height));

        await tester.enterText(field, 'models');
        await tester.pump();
        final editable = tester.widget<EditableText>(
          find.descendant(of: field, matching: find.byType(EditableText)),
        );
        expect(editable.controller.text, 'models');
      },
    );

    testWidgets('step actions are inset from the value field edges', (
      tester,
    ) async {
      await openDialog(
        tester,
        initialLabel: 'My Button',
        initialSteps: const [
          CustomKeyStep(type: CustomKeyStepType.text, value: 'a'),
        ],
        onResult: (_) {},
      );

      final field = tester.getRect(find.byKey(const Key('step-value-0')));
      final dropdown = tester.getRect(find.byKey(const Key('step-type-0')));
      final delete = tester.getRect(find.byKey(const Key('step-delete-0')));

      final sheet = tester.getRect(find.byType(MuxSheet));
      expect(field.left - sheet.left, closeTo(12, 0.5));
      expect(sheet.right - field.right, closeTo(12, 0.5));
      expect(dropdown.left - field.left, closeTo(11, 0.5));
      expect(delete.right, closeTo(field.right, 0.5));
      expect(delete.right, lessThanOrEqualTo(sheet.right - 12));
    });

    testWidgets('step actions stay inside the dialog on a narrow screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(308 * 3, 700 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(308, 700),
            textScaler: TextScaler.linear(1.3),
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showMuxSheet<(String, List<CustomKeyStep>)>(
                    context,
                    builder: (context, controller) =>
                        const CustomKeyButtonEditorDialog(
                          initialLabel: 'My Button',
                          initialSteps: [
                            CustomKeyStep(
                              type: CustomKeyStepType.text,
                              value: 'a',
                            ),
                          ],
                        ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final sheet = tester.getRect(find.byType(MuxSheet));
      final field = tester.getRect(find.byKey(const Key('step-value-0')));
      final delete = tester.getRect(find.byKey(const Key('step-delete-0')));
      final up = tester.getRect(find.byKey(const Key('step-up-0')));
      expect(field.width, greaterThan(200));
      expect(field.right, closeTo(sheet.right - 12, 0.5));
      expect(delete.right, closeTo(field.right, 0.5));
      expect(up.left, greaterThan(field.left));
    });

    testWidgets('type label stays legible on a phone-width dialog', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411 * 3, 891 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(411, 891),
            textScaler: TextScaler.linear(2),
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showMuxSheet<(String, List<CustomKeyStep>)>(
                    context,
                    builder: (context, controller) =>
                        const CustomKeyButtonEditorDialog(
                          initialLabel: 'My Button',
                          initialSteps: [
                            CustomKeyStep(
                              type: CustomKeyStepType.text,
                              value: 'a',
                            ),
                          ],
                        ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final field = tester.getRect(find.byKey(const Key('step-value-0')));
      final delete = tester.getRect(find.byKey(const Key('step-delete-0')));
      expect(delete.right, closeTo(field.right, 0.5));
      expect(delete.width, closeTo(44, 0.5));
      expect(tester.getSize(find.text('Text')).width, greaterThan(30));
    });

    testWidgets('delete, add step and save share the footer row', (
      tester,
    ) async {
      await openDialog(
        tester,
        initialLabel: 'My Button',
        initialSteps: const [
          CustomKeyStep(type: CustomKeyStepType.text, value: 'a'),
        ],
        onDelete: () {},
        onResult: (_) {},
      );

      final delete = tester.getRect(find.text('Delete'));
      final add = tester.getRect(find.text('+ Add step'));
      final save = tester.getRect(find.text('Save'));
      final cancel = tester.getRect(find.text('Cancel'));
      expect(add.center.dy, closeTo(delete.center.dy, 1));
      expect(save.center.dy, closeTo(delete.center.dy, 1));
      expect(delete.right, lessThan(add.left));
      expect(add.right, lessThan(save.left));
      expect(cancel.top, lessThan(delete.top));
      for (final label in ['Delete', '+ Add step', 'Save', 'Cancel']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        expect(
          paragraph.size.width,
          closeTo(paragraph.getMaxIntrinsicWidth(double.infinity), 0.5),
          reason: '$label is clipped',
        );
      }
    });

    testWidgets('action labels stay whole on a narrow dialog', (tester) async {
      tester.view.physicalSize = const Size(308 * 3, 700 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(308, 700),
            textScaler: TextScaler.linear(1.3),
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showMuxSheet<(String, List<CustomKeyStep>)>(
                    context,
                    builder: (context, controller) =>
                        CustomKeyButtonEditorDialog(
                          initialLabel: 'My Button',
                          initialSteps: const [
                            CustomKeyStep(
                              type: CustomKeyStepType.text,
                              value: 'a',
                            ),
                          ],
                          onDelete: () {},
                        ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final sheet = tester.getRect(find.byType(MuxSheet));
      for (final label in ['Delete', '+ Add step', 'Save', 'Cancel']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        expect(
          paragraph.size.width,
          closeTo(paragraph.getMaxIntrinsicWidth(double.infinity), 0.5),
          reason: '$label is clipped',
        );
        final rect = tester.getRect(find.text(label));
        expect(rect.left, greaterThanOrEqualTo(sheet.left));
        expect(rect.right, lessThanOrEqualTo(sheet.right));
        expect(rect.top, greaterThanOrEqualTo(sheet.top));
        expect(rect.bottom, lessThanOrEqualTo(sheet.bottom));
      }
    });
  });
}
