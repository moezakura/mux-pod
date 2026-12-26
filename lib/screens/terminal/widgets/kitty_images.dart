import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../../services/terminal/ansi_parser.dart';
import '../../../../services/terminal/font_calculator.dart';
import '../../../../services/terminal/kitty_diacritics.dart';

const int kKittyMaxImageBytes = 8 * 1024 * 1024;
const int kKittyMaxImagePixels = 8 * 1000 * 1000;
const int kKittyDecodedCacheBytes = 32 * 1024 * 1024;

class KittyPlacement {
  const KittyPlacement({
    required this.imageId,
    required this.placementId,
    required this.columns,
    required this.rows,
  });

  final int imageId;
  final int placementId;
  final int columns;
  final int rows;
}

class KittyPlaceholderCell {
  const KittyPlaceholderCell({
    required this.screenColumn,
    required this.imageId,
    required this.placementId,
    required this.imageRow,
    required this.imageColumn,
  });

  final int screenColumn;
  final int imageId;
  final int? placementId;
  final int imageRow;
  final int imageColumn;
}

class KittyDecodedImage {
  const KittyDecodedImage({required this.image, required this.byteSize});

  final ui.Image image;
  final int byteSize;
}

List<KittyPlaceholderCell> parseKittyPlaceholderCells(ParsedLine line) {
  if (!line.segments.any((s) => s.text.contains(kittyPlaceholderChar))) {
    return const <KittyPlaceholderCell>[];
  }

  final runes = <({int rune, AnsiStyle style})>[];
  for (final segment in line.segments) {
    for (final rune in segment.text.runes) {
      runes.add((rune: rune, style: segment.style));
    }
  }

  final cells = <KittyPlaceholderCell>[];
  var column = 0;
  KittyPlaceholderCell? previous;

  int? pendingColumn;
  AnsiStyle? pendingStyle;
  final pendingMarks = <int>[];

  void finalizePending() {
    final cellColumn = pendingColumn;
    final style = pendingStyle;
    if (cellColumn == null || style == null) {
      pendingColumn = null;
      pendingStyle = null;
      pendingMarks.clear();
      return;
    }
    final fg = style.foreground;
    if (fg == null) {
      previous = null;
    } else {
      final lowImageId = fg.toARGB32() & 0xffffff;
      final underline = style.underlineColor;
      final placementId = underline == null
          ? null
          : underline.toARGB32() & 0xffffff;
      final prev = previous;
      final samePrevious =
          prev != null &&
          prev.screenColumn + 1 == cellColumn &&
          (prev.imageId & 0xffffff) == lowImageId &&
          prev.placementId == placementId;

      final markCount = pendingMarks.length;
      final rowMark = markCount >= 1
          ? kittyDiacriticIndex[pendingMarks[0]]
          : null;
      final colMark = markCount >= 2
          ? kittyDiacriticIndex[pendingMarks[1]]
          : null;
      final highMark = markCount >= 3
          ? kittyDiacriticIndex[pendingMarks[2]]
          : null;

      var imageRow = rowMark ?? 0;
      var imageColumn = colMark ?? 0;
      var high = highMark ?? 0;
      if (prev != null && samePrevious) {
        imageRow = rowMark ?? prev.imageRow;
        final sameRow = rowMark == null || prev.imageRow == imageRow;
        if (colMark != null) {
          imageColumn = colMark;
        } else if (sameRow) {
          imageColumn = prev.imageColumn + 1;
        }
        if (highMark != null) {
          high = highMark;
        } else if (sameRow &&
            (colMark == null || prev.imageColumn + 1 == colMark)) {
          high = (prev.imageId >> 24) & 0xff;
        }
      }
      final imageId = lowImageId | ((high & 0xff) << 24);

      final cell = KittyPlaceholderCell(
        screenColumn: cellColumn,
        imageId: imageId,
        placementId: placementId,
        imageRow: imageRow,
        imageColumn: imageColumn,
      );
      cells.add(cell);
      previous = cell;
    }
    pendingColumn = null;
    pendingStyle = null;
    pendingMarks.clear();
  }

  for (var i = 0; i < runes.length; i++) {
    final entry = runes[i];
    final rune = entry.rune;

    if (rune == kittyPlaceholderCodePoint) {
      finalizePending();
      pendingColumn = column;
      pendingStyle = entry.style;
      pendingMarks.clear();
      column++;
      continue;
    }

    if (pendingColumn != null && kittyDiacriticIndex.containsKey(rune)) {
      if (pendingMarks.length < 3) {
        pendingMarks.add(rune);
      }
      continue;
    }

    if (pendingColumn != null) {
      finalizePending();
    }

    final nextRune = i + 1 < runes.length ? runes[i + 1].rune : null;
    column += FontCalculator.getCharDisplayWidthWithContext(rune, nextRune);
    previous = null;
  }
  finalizePending();

  return cells;
}

class KittyImages {
  KittyImages({int maxDecodedBytes = kKittyDecodedCacheBytes})
    : _maxDecodedBytes = maxDecodedBytes > 0
          ? maxDecodedBytes
          : kKittyDecodedCacheBytes;

  static const int maxImageBytes = kKittyMaxImageBytes;
  static const int maxImagePixels = kKittyMaxImagePixels;
  static const int maxDecodedCacheBytes = kKittyDecodedCacheBytes;

  final int _maxDecodedBytes;
  final Map<int, KittyDecodedImage> _images = <int, KittyDecodedImage>{};
  final Map<int, Map<int, KittyPlacement>> _placements =
      <int, Map<int, KittyPlacement>>{};
  final Map<int, int> _generations = <int, int>{};
  final Map<int, ValueNotifier<int>> _imageNotifiers =
      <int, ValueNotifier<int>>{};
  final Map<int, int> _listenerCounts = <int, int>{};

  int _decodedBytes = 0;
  int _pendingBytes = 0;
  int _pendingCount = 0;
  int _generation = 0;
  int _revision = 0;
  bool _disposed = false;

  void Function()? onMemoryChanged;

  int get decodedBytes => _decodedBytes;

  int get revision => _revision;

  int get cachedImageCount => _images.length;

  List<int> get cachedImageIds => List<int>.unmodifiable(_images.keys);

  bool hasDecodedImage(int imageId) => _images.containsKey(imageId);

  void addImageListener(int imageId, VoidCallback listener) {
    if (_disposed) return;
    final notifier = _imageNotifiers.putIfAbsent(
      imageId,
      () => ValueNotifier<int>(0),
    );
    notifier.addListener(listener);
    _listenerCounts[imageId] = (_listenerCounts[imageId] ?? 0) + 1;
  }

  void removeImageListener(int imageId, VoidCallback listener) {
    final notifier = _imageNotifiers[imageId];
    if (notifier == null) return;
    notifier.removeListener(listener);
    final count = (_listenerCounts[imageId] ?? 1) - 1;
    if (count <= 0) {
      _listenerCounts.remove(imageId);
      _imageNotifiers.remove(imageId);
      notifier.dispose();
    } else {
      _listenerCounts[imageId] = count;
    }
  }

  KittyPlacement? placementFor(int imageId, int? placementId) {
    final byImage = _placements[imageId];
    if (byImage == null || byImage.isEmpty) return null;
    if (placementId != null) return byImage[placementId];
    return byImage.values.last;
  }

  KittyDecodedImage? decodedImageFor(int imageId) {
    final image = _images.remove(imageId);
    if (image == null) return null;
    _images[imageId] = image;
    return image;
  }

  void trimTo(int maxDecodedBytes) {
    if (_disposed) return;
    final limit = maxDecodedBytes < 0 ? 0 : maxDecodedBytes;
    final evicted = <int>[];
    while ((_decodedBytes > limit || _images.length > 512) &&
        _images.isNotEmpty) {
      final oldestId = _images.keys.first;
      final oldest = _images.remove(oldestId)!;
      _decodedBytes -= oldest.byteSize;
      oldest.image.dispose();
      evicted.add(oldestId);
    }
    if (evicted.isEmpty) return;
    for (final id in evicted) {
      _notifyImage(id);
    }
    onMemoryChanged?.call();
  }

  void accept(Map<String, String> fields, Uint8List bytes) {
    if (_disposed) return;
    final action = fields['a']?.trim();
    if (action == 't' || action == 'T') {
      _acceptTransmit(fields, bytes);
      if (fields['U']?.trim() == '1') {
        _acceptVirtualPlacement(fields);
      }
      return;
    }
    if (action == 'p') {
      if (fields['U']?.trim() == '1') {
        _acceptVirtualPlacement(fields);
      }
      return;
    }
    if (action == 'd' || action == 'D') {
      _acceptDelete(fields);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final image in _images.values) {
      image.image.dispose();
    }
    _images.clear();
    _decodedBytes = 0;
    _placements.clear();
    _generations.clear();
    for (final notifier in _imageNotifiers.values) {
      notifier.dispose();
    }
    _imageNotifiers.clear();
    _listenerCounts.clear();
    onMemoryChanged = null;
  }

  void _acceptTransmit(Map<String, String> fields, Uint8List bytes) {
    final dimensions = _pngDimensions(bytes);
    if (dimensions == null) return;
    final imageId = _intField(fields, 'i');
    if (imageId == null || imageId < 0 || imageId > 0xffffffff) return;

    // Bound concurrent decoder work even for a stream of tiny compressed PNGs.
    final cost = dimensions.width * dimensions.height * 4 + bytes.length;
    if (_pendingCount >= 16 ||
        _pendingBytes + cost > kKittyDecodedCacheBytes + kKittyMaxImageBytes) {
      return;
    }
    _pendingBytes += cost;
    _pendingCount++;
    final token = ++_generation;
    _generations[imageId] = token;
    final old = _images.remove(imageId);
    if (old != null) {
      _decodedBytes -= old.byteSize;
      old.image.dispose();
      _notifyImage(imageId);
      onMemoryChanged?.call();
    }
    unawaited(
      _decodeImage(imageId, token, bytes).whenComplete(() {
        _pendingBytes -= cost;
        _pendingCount--;
        if (_generations[imageId] == token) _generations.remove(imageId);
      }),
    );
  }

  void _acceptVirtualPlacement(Map<String, String> fields) {
    final imageId = _intField(fields, 'i');
    if (imageId == null || imageId < 0 || imageId > 0xffffffff) return;
    final placementRaw = _intField(fields, 'p');
    if (fields.containsKey('p') && placementRaw == null) return;
    final placementId = placementRaw ?? 0;
    final columns = _intField(fields, 'c');
    final rows = _intField(fields, 'r');
    if (columns == null || rows == null || columns <= 0 || rows <= 0) return;

    if (!_placements.containsKey(imageId) && _placements.length >= 512) {
      _deleteImage(_placements.keys.first);
    }
    final byImage = _placements.putIfAbsent(
      imageId,
      () => <int, KittyPlacement>{},
    );
    byImage.remove(placementId);
    if (byImage.length >= 32) byImage.remove(byImage.keys.first);
    byImage[placementId] = KittyPlacement(
      imageId: imageId,
      placementId: placementId,
      columns: columns,
      rows: rows,
    );
    _notifyImage(imageId);
  }

  void _acceptDelete(Map<String, String> fields) {
    final delete = fields['d']?.trim();
    switch (delete) {
      case 'i':
      case 'I':
        final imageId = _intField(fields, 'i');
        if (imageId == null || imageId < 0 || imageId > 0xffffffff) return;
        if (fields.containsKey('p')) {
          final placementId = _intField(fields, 'p');
          if (placementId == null) return;
          _removePlacement(imageId, placementId);
          if (delete == 'I' && (_placements[imageId]?.isEmpty ?? true)) {
            _deleteImage(imageId);
          }
        } else if (delete == 'I') {
          _deleteImage(imageId);
        } else {
          final removed = _placements.remove(imageId);
          if (removed != null && removed.isNotEmpty) {
            _notifyImage(imageId);
          }
        }
        return;
    }
  }

  void _deleteImage(int imageId) {
    _generations.remove(imageId);
    var changed = false;
    final cached = _images.remove(imageId);
    if (cached != null) {
      _decodedBytes -= cached.byteSize;
      cached.image.dispose();
      changed = true;
    }
    if (_placements.remove(imageId) != null) changed = true;
    _notifyImage(imageId);
    if (changed) onMemoryChanged?.call();
  }

  void _removePlacement(int imageId, int placementId) {
    final byImage = _placements[imageId];
    if (byImage == null) return;
    if (byImage.remove(placementId) != null) {
      if (byImage.isEmpty) _placements.remove(imageId);
      _notifyImage(imageId);
    }
  }

  void _notifyImage(int imageId) {
    if (_disposed) return;
    _revision++;
    _imageNotifiers[imageId]?.value++;
  }

  Future<void> _decodeImage(int imageId, int token, Uint8List bytes) async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      image = frame.image;
      if (_disposed || _generations[imageId] != token) {
        image.dispose();
        return;
      }
      if (image.width * image.height > kKittyMaxImagePixels) {
        image.dispose();
        return;
      }
      final byteSize = image.width * image.height * 4;
      if (byteSize > _maxDecodedBytes) {
        image.dispose();
        _notifyImage(imageId);
        return;
      }

      final existing = _images.remove(imageId);
      if (existing != null) {
        _decodedBytes -= existing.byteSize;
        existing.image.dispose();
      }
      _images[imageId] = KittyDecodedImage(image: image, byteSize: byteSize);
      _decodedBytes += byteSize;
      image = null;

      trimTo(_maxDecodedBytes);
      _notifyImage(imageId);
      onMemoryChanged?.call();
    } catch (_) {
      image?.dispose();
    } finally {
      codec?.dispose();
    }
  }

  static int? _intField(Map<String, String> fields, String key) {
    final raw = fields[key];
    if (raw == null) return null;
    return int.tryParse(raw.trim());
  }

  static ({int width, int height})? _pngDimensions(Uint8List bytes) {
    if (bytes.length < 24 || bytes.length > kKittyMaxImageBytes) return null;
    const signature = <int>[0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return null;
    }
    if (bytes[12] != 0x49 ||
        bytes[13] != 0x48 ||
        bytes[14] != 0x44 ||
        bytes[15] != 0x52) {
      return null;
    }
    final width =
        (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
    final height =
        (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
    if (width <= 0 || height <= 0) return null;
    if (width > kKittyMaxImagePixels ~/ height) return null;
    return (width: width, height: height);
  }
}

class KittyImageScope extends InheritedWidget {
  const KittyImageScope({
    super.key,
    required this.images,
    required super.child,
  });

  final KittyImages images;

  static KittyImages? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KittyImageScope>()?.images;

  static KittyImages of(BuildContext context) {
    final images = maybeOf(context);
    assert(images != null, 'No KittyImageScope found in context');
    return images!;
  }

  @override
  bool updateShouldNotify(KittyImageScope oldWidget) =>
      !identical(images, oldWidget.images);
}

class KittyImageStripPainter extends CustomPainter {
  KittyImageStripPainter({
    required this.images,
    required this.revision,
    required this.cells,
    required this.cellWidth,
    required this.cellHeight,
  });

  final KittyImages? images;
  final int revision;
  final List<KittyPlaceholderCell> cells;
  final double cellWidth;
  final double cellHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final store = images;
    if (store == null || cells.isEmpty || cellWidth <= 0 || cellHeight <= 0) {
      return;
    }
    canvas.save();
    // Adjacent rows often meet at a fractional physical pixel. Antialiasing
    // each edge independently leaves a translucent line through the image.
    canvas.clipRect(
      Rect.fromLTRB(0, -1, size.width, size.height + 1),
      doAntiAlias: false,
    );
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.medium;

    var i = 0;
    while (i < cells.length) {
      final first = cells[i];
      final placement = store.placementFor(first.imageId, first.placementId);
      final decoded = store.decodedImageFor(first.imageId);
      if (placement == null || decoded == null) {
        i++;
        continue;
      }

      var endColumn = first.imageColumn;
      var endScreenColumn = first.screenColumn;
      var j = i + 1;
      while (j < cells.length) {
        final candidate = cells[j];
        if (candidate.imageId != first.imageId ||
            candidate.placementId != first.placementId ||
            candidate.imageRow != first.imageRow ||
            candidate.imageColumn != endColumn + 1 ||
            candidate.screenColumn != endScreenColumn + 1) {
          break;
        }
        endColumn = candidate.imageColumn;
        endScreenColumn = candidate.screenColumn;
        j++;
      }

      _paintStrip(canvas, paint, placement, decoded.image, first, endColumn);
      i = j;
    }
    canvas.restore();
  }

  void _paintStrip(
    Canvas canvas,
    Paint paint,
    KittyPlacement placement,
    ui.Image image,
    KittyPlaceholderCell first,
    int endImageColumn,
  ) {
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();
    if (imageWidth <= 0 || imageHeight <= 0) return;

    final rectWidth = placement.columns * cellWidth;
    final rectHeight = placement.rows * cellHeight;
    final scale = math.min(rectWidth / imageWidth, rectHeight / imageHeight);
    if (scale <= 0) return;

    final drawnWidth = imageWidth * scale;
    final drawnHeight = imageHeight * scale;
    final offsetX = (rectWidth - drawnWidth) / 2;
    final offsetY = (rectHeight - drawnHeight) / 2;

    final cellTop = first.imageRow * cellHeight;
    final cellBottom = cellTop + cellHeight;
    final bandTop = math.max(cellTop, offsetY);
    final bandBottom = math.min(cellBottom, offsetY + drawnHeight);
    if (bandBottom <= bandTop) return;

    final groupStartX = first.imageColumn * cellWidth;
    final groupEndX = (endImageColumn + 1) * cellWidth;
    final left = math.max(groupStartX, offsetX);
    final right = math.min(groupEndX, offsetX + drawnWidth);
    if (right <= left) return;

    // Impeller can antialias the edge of a sampled texture even when the
    // paint is not antialiased. Clip the whole placement, not a sliced quad.
    final originX = first.screenColumn * cellWidth - groupStartX;
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(
        originX + left,
        first.imageRow == 0 ? 0 : -1,
        originX + right,
        cellHeight + (first.imageRow + 1 < placement.rows ? 1 : 0),
      ),
      doAntiAlias: false,
    );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, imageWidth, imageHeight),
      Rect.fromLTWH(
        originX + offsetX,
        offsetY - cellTop,
        drawnWidth,
        drawnHeight,
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(KittyImageStripPainter oldDelegate) =>
      oldDelegate.images != images ||
      oldDelegate.revision != revision ||
      !identical(oldDelegate.cells, cells) ||
      oldDelegate.cellWidth != cellWidth ||
      oldDelegate.cellHeight != cellHeight;
}
