import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_text_field.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {MuxTokens tokens = MuxTokens.dark}) => MaterialApp(
  theme: ThemeData(extensions: [tokens]),
  home: Scaffold(
    body: Center(child: SizedBox(width: 360, child: child)),
  ),
);

InputDecoration _decoration(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).decoration!;

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('renders label and helper with section and meta tokens', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const MuxTextField(label: 'Host', helperText: 'IP or domain')),
    );

    final label = tester.widget<Text>(find.text('Host'));
    expect(label.style!.color, tokens.t2);
    expect(label.style!.fontWeight, FontWeight.w500);

    final helper = tester.widget<Text>(find.text('IP or domain'));
    expect(helper.style!.color, tokens.t3);
  });

  testWidgets('enabled placeholder meets 4.5:1 contrast in light theme', (
    tester,
  ) async {
    const light = MuxTokens.light;
    await tester.pumpWidget(
      _wrap(const MuxTextField(hintText: 'example.com'), tokens: light),
    );

    final hintColor = _decoration(tester).hintStyle!.color!;
    expect(hintColor, light.t2);
    final ratio =
        (light.bg1.computeLuminance() + 0.05) /
        (hintColor.computeLuminance() + 0.05);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  testWidgets('uses bg1 fill, l1 8px border and at least 44px height', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const MuxTextField()));

    final decoration = _decoration(tester);
    expect(decoration.filled, isTrue);
    expect(decoration.fillColor, tokens.bg1);

    final border = decoration.enabledBorder! as OutlineInputBorder;
    expect(border.borderRadius, BorderRadius.circular(8));
    expect(border.borderSide.color, tokens.l1);
    expect(border.borderSide.width, 1);

    expect(decoration.constraints, isNotNull);
    expect(decoration.constraints!.minHeight, MuxSizes.ctlH);
    expect(
      tester.getSize(find.byType(TextField)).height,
      greaterThanOrEqualTo(MuxSizes.ctlH),
    );
  });

  testWidgets('focusing via FocusNode selects the accentRing focused border', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(_wrap(MuxTextField(focusNode: focusNode)));

    expect(focusNode.hasFocus, isFalse);
    var decorator = tester.widget<InputDecorator>(find.byType(InputDecorator));
    expect(decorator.isFocused, isFalse);
    final focusedBorder =
        decorator.decoration.focusedBorder! as OutlineInputBorder;
    expect(focusedBorder.borderSide.color, tokens.accentRing);
    expect(focusedBorder.borderSide.width, 1);
    expect(focusedBorder.borderRadius, BorderRadius.circular(8));

    focusNode.requestFocus();
    await tester.pump();

    expect(focusNode.hasFocus, isTrue);
    decorator = tester.widget<InputDecorator>(find.byType(InputDecorator));
    expect(decorator.isFocused, isTrue);
  });

  testWidgets('errorText renders badInk text and error borders', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const MuxTextField(label: 'Host', errorText: 'Required')),
    );

    final errorText = tester.widget<Text>(find.text('Required'));
    expect(errorText.style!.color, tokens.badInk);

    final decoration = _decoration(tester);
    final errorBorder = decoration.errorBorder! as OutlineInputBorder;
    final focusedErrorBorder =
        decoration.focusedErrorBorder! as OutlineInputBorder;
    expect(errorBorder.borderSide.color, tokens.badInk);
    expect(errorBorder.borderSide.width, 1);
    expect(errorBorder.borderRadius, BorderRadius.circular(8));
    expect(focusedErrorBorder.borderSide.color, tokens.badInk);
  });

  testWidgets('controller drives the field and callbacks fire on edit/submit', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'old host');
    addTearDown(controller.dispose);
    final changes = <String>[];
    final submits = <String>[];

    await tester.pumpWidget(
      _wrap(
        MuxTextField(
          controller: controller,
          onChanged: changes.add,
          onSubmitted: submits.add,
        ),
      ),
    );

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller,
      same(controller),
    );
    expect(controller.text, 'old host');

    await tester.enterText(find.byType(TextField), 'new host');
    await tester.pump();
    expect(controller.text, 'new host');
    expect(changes, ['new host']);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(submits, ['new host']);
  });

  testWidgets('passes obscureText and prefix/suffix icons through', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxTextField(
          obscureText: true,
          prefixIcon: Icon(Icons.lock_outline),
          suffixIcon: Icon(Icons.visibility_outlined),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isTrue,
    );
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(field.decoration!.prefixIcon, isA<Icon>());
    expect(field.decoration!.suffixIcon, isA<Icon>());
    expect(field.decoration!.prefixIconConstraints!.minWidth, MuxSizes.ctlH);
    expect(field.decoration!.prefixIconConstraints!.minHeight, MuxSizes.ctlH);
    expect(field.decoration!.suffixIconConstraints!.minWidth, MuxSizes.ctlH);
    expect(field.decoration!.suffixIconConstraints!.minHeight, MuxSizes.ctlH);
  });

  testWidgets('disabled field dims text, label and hint with t4', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxTextField(
          enabled: false,
          label: 'Host',
          hintText: 'example.com',
          initialValue: 'fixed',
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
    expect(field.readOnly, isFalse);
    expect(field.style!.color, tokens.t4);
    expect(field.decoration!.hintStyle!.color, tokens.t4);
    expect(tester.widget<Text>(find.text('Host')).style!.color, tokens.t4);
  });

  testWidgets('readOnly field stays enabled and blocks edits', (tester) async {
    final controller = TextEditingController(text: 'fixed');
    addTearDown(controller.dispose);
    final changes = <String>[];

    await tester.pumpWidget(
      _wrap(
        MuxTextField(
          controller: controller,
          readOnly: true,
          onChanged: changes.add,
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isTrue);
    expect(field.readOnly, isTrue);
    expect(field.style!.color, tokens.t1);

    await tester.enterText(find.byType(TextField), 'changed');
    await tester.pump();
    expect(controller.text, 'fixed');
    expect(changes, isEmpty);
  });
}
