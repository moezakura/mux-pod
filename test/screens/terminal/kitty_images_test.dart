import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:flutter_muxpod/providers/settings_provider.dart';
import 'package:flutter_muxpod/providers/terminal_display_provider.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/ansi_display_model.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/ansi_line_row.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/ansi_text_view.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/kitty_images.dart';
import 'package:flutter_muxpod/services/terminal/ansi_models.dart';
import 'package:flutter_muxpod/services/terminal/ansi_sgr_parser.dart';
import 'package:flutter_muxpod/services/terminal/font_calculator.dart';
import 'package:flutter_muxpod/services/terminal/kitty_diacritics.dart';

import '../../helpers/fake_settings_notifier.dart';

const Color _background = Color(0xFF1E1E1E);
const Color _foreground = Color(0xFFD4D4D4);
const int _imageId = 0x123456;
const int _placementId = 0x654321;
const int _otherImageId = 0x223344;

Uint8List _quadrantPng(int width, int height) {
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final right = x >= width / 2;
      final bottom = y >= height / 2;
      final r = (right == bottom) ? 255 : 0;
      final g = right ? 255 : 0;
      final b = (!right && bottom) ? 255 : 0;
      image.setPixelRgba(x, y, r, g, b, 255);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List _solidPng(int width, int height, int r, int g, int b) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgba8(r, g, b, 255));
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List _fakePngHeader(int width, int height) {
  final bytes = Uint8List(24);
  const signature = <int>[0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  bytes.setRange(0, 8, signature);
  bytes.setRange(12, 16, const <int>[0x49, 0x48, 0x44, 0x52]);
  bytes[16] = (width >> 24) & 0xff;
  bytes[17] = (width >> 16) & 0xff;
  bytes[18] = (width >> 8) & 0xff;
  bytes[19] = width & 0xff;
  bytes[20] = (height >> 24) & 0xff;
  bytes[21] = (height >> 16) & 0xff;
  bytes[22] = (height >> 8) & 0xff;
  bytes[23] = height & 0xff;
  return bytes;
}

String _rgbSgr(int id) =>
    '38;2;${(id >> 16) & 0xff};${(id >> 8) & 0xff};${id & 0xff}';

String _underlineSgr(int id) =>
    '58;2;${(id >> 16) & 0xff};${(id >> 8) & 0xff};${id & 0xff}';

String _placeholderCell(int row, int column) =>
    String.fromCharCode(kittyPlaceholderCodePoint) +
    String.fromCharCode(kittyPlaceholderDiacritics[row]) +
    String.fromCharCode(kittyPlaceholderDiacritics[column]);

String _placeholderRow(int row, {int columns = 2}) {
  final cells = <String>[
    for (var column = 0; column < columns; column++)
      _placeholderCell(row, column),
  ].join();
  return '\x1b[${_rgbSgr(_imageId)}m'
      '\x1b[${_underlineSgr(_placementId)}m'
      '$cells'
      '\x1b[39;59m';
}

void _transmit(KittyImages images, int id, Uint8List bytes) =>
    images.accept(<String, String>{'a': 't', 'f': '100', 'i': '$id'}, bytes);

void _place(
  KittyImages images,
  int id,
  int placementId,
  int columns,
  int rows,
) => images.accept(<String, String>{
  'a': 'p',
  'U': '1',
  'i': '$id',
  'p': '$placementId',
  'c': '$columns',
  'r': '$rows',
}, Uint8List(0));

void _deleteImage(KittyImages images, int id) => images.accept(<String, String>{
  'a': 'd',
  'd': 'I',
  'i': '$id',
}, Uint8List(0));

void _deletePlacement(KittyImages images, int id, int placementId) =>
    images.accept(<String, String>{
      'a': 'd',
      'd': 'i',
      'i': '$id',
      'p': '$placementId',
    }, Uint8List(0));

Future<void> _waitFor(WidgetTester tester, bool Function() condition) async {
  await tester.runAsync(() async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        throw StateError('timed out waiting for condition');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  });
}

Widget _buildRowHost({
  required KittyImages images,
  required String text,
  required GlobalKey boundaryKey,
}) {
  const fontSize = 14.0;
  const fontFamily = 'monospace';
  const terminalWidth = 200.0;
  final lineHeight = fontSize * FontCalculator.lineHeightRatio;
  final display = AnsiDisplayModel(
    foreground: _foreground,
    background: _background,
  );
  final lines = display.parsedLines(
    text: text,
    fontSize: fontSize,
    fontFamily: fontFamily,
  );
  final caretVisible = ValueNotifier<bool>(false);
  final baseTextStyle = TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize,
    height: FontCalculator.lineHeightRatio,
    color: _foreground,
  );

  return Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: boundaryKey,
        child: SizedBox(
          width: terminalWidth,
          height: lineHeight * lines.length + 6,
          child: ColoredBox(
            color: _background,
            child: KittyImageScope(
              images: images,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < lines.length; i++)
                    AnsiLineRow(
                      line: lines[i],
                      index: i,
                      content: display,
                      parsedLineCount: lines.length,
                      paneHeight: 24,
                      mode: TerminalMode.normal,
                      showTerminalCursor: false,
                      resolvedCaret: (x: 0, y: 0, draw: false),
                      caretVisible: caretVisible,
                      baseTextStyle: baseTextStyle,
                      fontSize: fontSize,
                      fontFamily: fontFamily,
                      terminalWidth: terminalWidth,
                      lineHeight: lineHeight,
                      needsHorizontalScroll: false,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<ByteData> _captureBoundary(
  WidgetTester tester,
  GlobalKey boundaryKey,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ByteData data;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.0);
    data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  return data;
}

Color _pixelAt(ByteData data, int width, int x, int y) {
  final offset = (y * width + x) * 4;
  return Color.fromARGB(
    data.getUint8(offset + 3),
    data.getUint8(offset),
    data.getUint8(offset + 1),
    data.getUint8(offset + 2),
  );
}

class _FixedTerminalDisplayNotifier extends TerminalDisplayNotifier {
  @override
  TerminalDisplayState build() => const TerminalDisplayState(
    paneWidth: 80,
    paneHeight: 24,
    screenWidth: 400.0,
    screenHeight: 800.0,
    calculatedFontSize: 14.0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SGR 58 consumes its payload in semicolon and colon forms', () {
    final parser = AnsiSgrParser();
    const style = AnsiStyle.defaultStyle;
    final semicolon = parser.apply('38;2;18;52;86;58;2;101;67;33', style);
    expect(semicolon.foreground, const Color(0xFF123456));
    expect(semicolon.underlineColor, const Color(0xFF654321));
    expect(semicolon.background, isNull);
    expect(semicolon.dim, isFalse);

    final colon = parser.apply('38:2::18:52:86;58:2::101:67:33', style);
    expect(colon, semicolon);

    final cleared = parser.apply('39;59', semicolon);
    expect(cleared.foreground, isNull);
    expect(cleared.underlineColor, isNull);
  });

  test('limits keep the protocol bounds', () {
    expect(KittyImages.maxImageBytes, 8 * 1024 * 1024);
    expect(KittyImages.maxImagePixels, 8 * 1000 * 1000);
    expect(KittyImages.maxDecodedCacheBytes, 32 * 1024 * 1024);
  });

  testWidgets('renders cropped row strips and keeps adjacent text cells', (
    tester,
  ) async {
    final images = KittyImages();
    addTearDown(images.dispose);
    final boundaryKey = GlobalKey();
    const fontSize = 14.0;
    const lineHeightRatio = FontCalculator.lineHeightRatio;
    final lineHeight = fontSize * lineHeightRatio;
    final cellWidth =
        FontCalculator.measureCharWidthRatio('monospace') * fontSize;
    final imageWidth = 20;
    final imageHeight = (imageWidth * lineHeight / cellWidth).round();
    final png = _quadrantPng(imageWidth, imageHeight);
    final text = 'A${_placeholderRow(0)}B\nA${_placeholderRow(1)}B';

    await tester.pumpWidget(
      _buildRowHost(images: images, text: text, boundaryKey: boundaryKey),
    );
    await tester.pump();

    final plainTexts = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((widget) => widget.text.toPlainText())
        .toList();
    expect(plainTexts, contains('A  B'));
    expect(plainTexts.every((t) => !t.contains(kittyPlaceholderChar)), isTrue);

    _transmit(images, _imageId, png);
    _place(images, _imageId, _placementId, 2, 2);
    await _waitFor(tester, () => images.hasDecodedImage(_imageId));
    await tester.pump();

    final data = await _captureBoundary(tester, boundaryKey);
    final boundaryWidth = 200;
    final x0 = (1.5 * cellWidth).round();
    final x1 = (2.5 * cellWidth).round();
    final y0 = (0.5 * lineHeight).round();
    final y1 = (1.5 * lineHeight).round();
    expect(_pixelAt(data, boundaryWidth, x0, y0), const Color(0xFFFF0000));
    expect(_pixelAt(data, boundaryWidth, x1, y0), const Color(0xFF00FF00));
    expect(_pixelAt(data, boundaryWidth, x0, y1), const Color(0xFF0000FF));
    expect(_pixelAt(data, boundaryWidth, x1, y1), const Color(0xFFFFFF00));

    _deleteImage(images, _imageId);
    await tester.pump();
    final afterDelete = await _captureBoundary(tester, boundaryKey);
    expect(_pixelAt(afterDelete, boundaryWidth, x0, y0), _background);
    expect(images.decodedBytes, 0);
    expect(images.hasDecodedImage(_imageId), isFalse);

    _place(images, _imageId, _placementId, 2, 2);
    _transmit(images, _imageId, png);
    await _waitFor(tester, () => images.hasDecodedImage(_imageId));
    await tester.pump();
    final afterReadd = await _captureBoundary(tester, boundaryKey);
    expect(
      _pixelAt(afterReadd, boundaryWidth, x0, y0),
      const Color(0xFFFF0000),
    );
  });

  testWidgets('supports image-first arrival and placement deletion', (
    tester,
  ) async {
    final images = KittyImages();
    addTearDown(images.dispose);
    final png = _quadrantPng(20, 24);
    _transmit(images, _imageId, png);
    _place(images, _imageId, _placementId, 2, 2);
    await _waitFor(tester, () => images.hasDecodedImage(_imageId));

    final boundaryKey = GlobalKey();
    const fontSize = 14.0;
    final lineHeight = fontSize * FontCalculator.lineHeightRatio;
    final cellWidth =
        FontCalculator.measureCharWidthRatio('monospace') * fontSize;
    await tester.pumpWidget(
      _buildRowHost(
        images: images,
        text: 'A${_placeholderRow(0)}B',
        boundaryKey: boundaryKey,
      ),
    );
    await tester.pump();
    final data = await _captureBoundary(tester, boundaryKey);
    final x = (1.5 * cellWidth).round();
    final y = (0.5 * lineHeight).round();
    expect(_pixelAt(data, 200, x, y), const Color(0xFFFF0000));

    _deletePlacement(images, _imageId, _placementId);
    await tester.pump();
    final blank = await _captureBoundary(tester, boundaryKey);
    expect(_pixelAt(blank, 200, x, y), _background);
    expect(images.hasDecodedImage(_imageId), isTrue);
  });

  testWidgets('rejects oversized, oversized-pixel and malformed images', (
    tester,
  ) async {
    final images = KittyImages();
    addTearDown(images.dispose);
    images.accept(<String, String>{
      'a': 't',
      'i': '1',
    }, Uint8List.fromList(<int>[1, 2, 3]));
    _transmit(images, 2, _fakePngHeader(4000, 2001));
    _transmit(images, 3, Uint8List(KittyImages.maxImageBytes + 1));
    _transmit(images, 4, _solidPng(16, 16, 1, 2, 3));
    await _waitFor(tester, () => images.hasDecodedImage(4));
    expect(images.cachedImageCount, 1);
    expect(images.hasDecodedImage(4), isTrue);
    expect(images.decodedBytes, 16 * 16 * 4);
  });

  testWidgets('decoded cache is a bounded LRU and dispose clears it', (
    tester,
  ) async {
    final images = KittyImages(maxDecodedBytes: 2500);
    var memoryEvents = 0;
    images.onMemoryChanged = () => memoryEvents++;
    final png = _solidPng(16, 16, 10, 20, 30);

    _transmit(images, 1, png);
    await _waitFor(tester, () => images.hasDecodedImage(1));
    _transmit(images, 2, png);
    await _waitFor(tester, () => images.hasDecodedImage(2));
    expect(images.decodedBytes, 2048);

    expect(images.decodedImageFor(1), isNotNull);
    _transmit(images, 3, png);
    await _waitFor(tester, () => images.hasDecodedImage(3));
    expect(images.cachedImageCount, 2);
    expect(images.cachedImageIds, <int>[1, 3]);
    expect(images.hasDecodedImage(2), isFalse);
    expect(images.decodedBytes, 2048);
    expect(memoryEvents, greaterThan(0));

    images.trimTo(1536);
    expect(images.cachedImageIds, <int>[3]);
    expect(images.decodedBytes, 1024);

    images.dispose();
    expect(images.decodedBytes, 0);
    expect(images.onMemoryChanged, isNull);
    _transmit(images, 4, png);
    expect(images.cachedImageCount, 0);
  });

  testWidgets('image notifications are scoped to the changed id', (
    tester,
  ) async {
    final images = KittyImages();
    addTearDown(images.dispose);
    var id1Events = 0;
    images.addImageListener(_imageId, () => id1Events++);
    final png = _solidPng(8, 8, 100, 0, 0);

    _transmit(images, _otherImageId, png);
    _place(images, _otherImageId, 1, 1, 1);
    await _waitFor(tester, () => images.hasDecodedImage(_otherImageId));
    expect(id1Events, 0);

    _transmit(images, _imageId, png);
    _place(images, _imageId, 1, 1, 1);
    await _waitFor(tester, () => images.hasDecodedImage(_imageId));
    expect(id1Events, greaterThan(0));
  });

  testWidgets(
    'deleting before decode completes invalidates the pending image',
    (tester) async {
      final images = KittyImages();
      addTearDown(images.dispose);
      final png = _solidPng(16, 16, 200, 100, 50);
      _transmit(images, 7, png);
      _deleteImage(images, 7);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      expect(images.hasDecodedImage(7), isFalse);
      expect(images.decodedBytes, 0);
    },
  );

  testWidgets('AnsiTextView finds the scope and keeps placeholder width', (
    tester,
  ) async {
    final images = KittyImages();
    addTearDown(images.dispose);
    final text = 'A${_placeholderRow(0)}B';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            () => FakeSettingsNotifier(
              settings: const AppSettings(
                keepScreenOn: false,
                adjustMode: 'manual',
                fontSize: 14.0,
              ),
            ),
          ),
          terminalDisplayProvider.overrideWith(
            () => _FixedTerminalDisplayNotifier(),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: KittyImageScope(
              images: images,
              child: AnsiTextView(
                text: text,
                paneWidth: 80,
                paneHeight: 24,
                zoomEnabled: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final richTexts = tester.widgetList<RichText>(find.byType(RichText));
    expect(
      richTexts.any((widget) => widget.text.toPlainText().contains('A  B')),
      isTrue,
    );
    expect(
      richTexts.every(
        (widget) => !widget.text.toPlainText().contains(kittyPlaceholderChar),
      ),
      isTrue,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is KittyImageStripPainter,
      ),
      findsOneWidget,
    );
  });
}
