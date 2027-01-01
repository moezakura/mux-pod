import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/settings_provider.dart';
import 'package:flutter_muxpod/theme/app_theme.dart';
import 'package:flutter_muxpod/widgets/image_transfer_confirm_dialog.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';
import 'package:flutter_muxpod/widgets/mux_segmented_control.dart';
import 'package:flutter_test/flutter_test.dart';

final Uint8List _imageBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

Future<void> _openDialog(
  WidgetTester tester, {
  required AppSettings settings,
  required ValueChanged<ImageTransferOptions?> onResult,
  Size size = const Size(390, 844),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async {
                final result = await ImageTransferConfirmDialog.show(
                  context,
                  remotePath: '/tmp/out.png',
                  imageBytes: _imageBytes,
                  imageName: 'photo.png',
                  settings: settings,
                );
                onResult(result);
              },
              child: const Text('Open image dialog'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open image dialog'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('custom resize preset is selected while advanced is collapsed', (
    tester,
  ) async {
    await _openDialog(
      tester,
      settings: const AppSettings(
        imageResizePreset: 'custom',
        imageMaxWidth: 1280,
        imageMaxHeight: 720,
      ),
      onResult: (_) {},
    );

    expect(find.text('Custom Size'), findsNothing);
    final resizeControl = tester
        .widgetList<MuxSegmentedControl>(find.byType(MuxSegmentedControl))
        .firstWhere(
          (control) =>
              control.segments.any((segment) => segment.label == 'Custom'),
        );
    final custom = resizeControl.segments.firstWhere(
      (segment) => segment.label == 'Custom',
    );
    expect(custom.selected, isTrue);
    expect(
      resizeControl.segments.where((segment) => segment.selected),
      hasLength(1),
    );
    expect(find.text('Custom'), findsOneWidget);
  });

  testWidgets('tapping custom preset selects it', (tester) async {
    await _openDialog(
      tester,
      settings: const AppSettings(imageResizePreset: 'large'),
      onResult: (_) {},
    );

    await tester.tap(find.text('Custom'));
    await tester.pump();

    final resizeControl = tester
        .widgetList<MuxSegmentedControl>(find.byType(MuxSegmentedControl))
        .firstWhere(
          (control) =>
              control.segments.any((segment) => segment.label == 'Custom'),
        );
    expect(
      resizeControl.segments
          .firstWhere((segment) => segment.label == 'Custom')
          .selected,
      isTrue,
    );
  });

  testWidgets('custom preset and controls stay usable at 320px and 2x text', (
    tester,
  ) async {
    await _openDialog(
      tester,
      settings: const AppSettings(
        imageResizePreset: 'custom',
        imageMaxWidth: 1600,
        imageMaxHeight: 1200,
      ),
      size: const Size(320, 568),
      textScale: 2.0,
      onResult: (_) {},
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Custom'), findsOneWidget);

    final cancel = find.widgetWithText(MuxButton, 'Cancel');
    final upload = find.widgetWithText(MuxButton, 'Upload');
    expect(cancel, findsOneWidget);
    expect(upload, findsOneWidget);
    expect(tester.getSize(cancel).height, greaterThanOrEqualTo(44));
    expect(tester.getSize(upload).height, greaterThanOrEqualTo(44));

    final advanced = find.text('Advanced');
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final apply = find.widgetWithText(MuxButton, 'Apply');
    await tester.ensureVisible(apply);
    await tester.pumpAndSettle();
    expect(apply, findsOneWidget);
    expect(tester.getSize(apply).height, greaterThanOrEqualTo(44));
  });

  testWidgets('custom preset uploads effective settings dimensions', (
    tester,
  ) async {
    ImageTransferOptions? result;
    await _openDialog(
      tester,
      settings: const AppSettings(
        imageResizePreset: 'custom',
        imageMaxWidth: 1280,
        imageMaxHeight: 720,
      ),
      onResult: (value) => result = value,
    );

    await tester.tap(find.widgetWithText(MuxButton, 'Upload'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.resizePreset, ImageResizePreset.custom);
    expect(result!.effectiveMaxWidth, 1280);
    expect(result!.effectiveMaxHeight, 720);
    expect(result!.remotePath, '/tmp/out.png');
  });
}
