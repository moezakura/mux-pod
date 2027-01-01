import 'package:flutter/widgets.dart';

Key settingsRowKey(String id) => ValueKey<String>('settings-row-$id');

String settingsRevealRowId(String id) => switch (id) {
  'imageJpegQuality' => 'imageOutputFormat',
  'imageMaxWidth' || 'imageMaxHeight' => 'imageResize',
  'modifierKeys' ||
  'specialKeys' ||
  'arrowKeys' ||
  'shortcutKeys' ||
  'overlayPosition' => 'keyOverlay',
  _ => id,
};
