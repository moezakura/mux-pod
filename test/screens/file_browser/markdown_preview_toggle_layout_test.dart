import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/screens/file_browser/markdown_preview_screen.dart';

import '../../helpers/fake_sftp_client.dart';
import 'helpers/markdown_preview_pump.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void expectLabelFits(WidgetTester tester, String label) {
    final finder = find.text(label);
    expect(finder, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(finder);
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '"$label" must not be ellipsized',
    );
  }

  for (final (width, scale) in const [
    (390.0, 1.0),
    (390.0, 1.6),
    (390.0, 2.0),
    (320.0, 1.0),
    (320.0, 1.6),
    (320.0, 2.0),
  ]) {
    testWidgets('Raw/Rendered の日本語ラベルが幅 $width・拡大率 $scale で収まる', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        locale: const Locale('ja'),
        physicalSize: Size(width, 844),
        textScaler: TextScaler.linear(scale),
        sftpClient: FakeSftpClient(
          contentsByPath: {
            '/home/user/docs/readme.md': bytes('# Title\n\nBody\n'),
          },
        ),
      );

      expectLabelFits(tester, 'Raw');
      expectLabelFits(tester, 'レンダリング');

      await tester.tap(find.text('Raw'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      expectLabelFits(tester, 'レンダリング');
    });
  }

  testWidgets('幅 390 の英語表示でもラベルが収まる', (tester) async {
    await pumpScreen(
      tester,
      locale: const Locale('en'),
      physicalSize: const Size(390, 844),
      sftpClient: FakeSftpClient(
        contentsByPath: {
          '/home/user/docs/readme.md': bytes('# Title\n\nBody\n'),
        },
      ),
    );

    expectLabelFits(tester, 'Raw');
    expectLabelFits(tester, 'Rendered');
  });

  testWidgets('MarkdownPreviewScreen.rawScrollKey が公開されている', (tester) async {
    expect(MarkdownPreviewScreen.rawScrollKey, isNotNull);
    expect(MarkdownPreviewScreen.renderedScrollKey, isNotNull);
  });
}
