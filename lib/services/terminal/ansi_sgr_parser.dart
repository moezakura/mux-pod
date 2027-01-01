import 'package:flutter/material.dart';

import 'ansi_models.dart';

/// SGR (Select Graphic Rendition) パラメータ解釈器
///
/// ANSIエスケープシーケンスのSGRパラメータ文字列を解釈して [AnsiStyle] を
/// 更新する。標準8色・明るい8色・256色パレットを保持する。
class AnsiSgrParser {
  /// 標準8色（通常）
  static const List<Color> standardColors = [
    Color(0xFF000000), // 0: Black
    Color(0xFFCD3131), // 1: Red
    Color(0xFF0DBC79), // 2: Green
    Color(0xFFE5E510), // 3: Yellow
    Color(0xFF2472C8), // 4: Blue
    Color(0xFFBC3FBC), // 5: Magenta
    Color(0xFF11A8CD), // 6: Cyan
    Color(0xFFE5E5E5), // 7: White
  ];

  /// 標準8色（明るい）
  static const List<Color> brightColors = [
    Color(0xFF666666), // 8: Bright Black
    Color(0xFFF14C4C), // 9: Bright Red
    Color(0xFF23D18B), // 10: Bright Green
    Color(0xFFF5F543), // 11: Bright Yellow
    Color(0xFF3B8EAE), // 12: Bright Blue
    Color(0xFFD670D6), // 13: Bright Magenta
    Color(0xFF29B8DB), // 14: Bright Cyan
    Color(0xFFFFFFFF), // 15: Bright White
  ];

  /// デフォルトの前景色（256色パレットの範囲外フォールバック）
  final Color defaultForeground;

  /// デフォルトの背景色
  final Color defaultBackground;

  AnsiSgrParser({
    this.defaultForeground = const Color(0xFFD4D4D4),
    this.defaultBackground = const Color(0xFF1E1E1E),
  });

  /// SGRパラメータを解析してスタイルを更新
  AnsiStyle apply(String params, AnsiStyle current) {
    if (params.isEmpty) {
      return AnsiStyle.defaultStyle;
    }

    final raw = params.split(';');
    var style = current;
    var i = 0;

    while (i < raw.length) {
      final token = raw[i];
      final colon = token.indexOf(':');
      final code =
          int.tryParse(colon < 0 ? token : token.substring(0, colon)) ?? 0;

      if (colon >= 0) {
        final sub = token.split(':');
        switch (code) {
          case 4:
            style = style.copyWith(underline: true);
            break;
          case 38:
            final color = _colorFromSubparams(sub);
            if (color != null) {
              style = style.copyWith(foreground: color);
            }
            break;
          case 48:
            final color = _colorFromSubparams(sub);
            if (color != null) {
              style = style.copyWith(background: color);
            }
            break;
          case 58:
            final color = _colorFromSubparams(sub);
            if (color != null) {
              style = style.copyWith(underlineColor: color);
            }
            break;
          default:
            style = _applyScalar(code, style);
        }
        i++;
        continue;
      }

      switch (code) {
        case 4:
          style = style.copyWith(underline: true);
          break;
        case 38:
          final extended = _consumeExtendedColorSemicolon(raw, i + 1);
          if (extended.color != null) {
            style = style.copyWith(foreground: extended.color);
          }
          i += extended.consumed;
          break;
        case 48:
          final extended = _consumeExtendedColorSemicolon(raw, i + 1);
          if (extended.color != null) {
            style = style.copyWith(background: extended.color);
          }
          i += extended.consumed;
          break;
        case 58:
          final extended = _consumeExtendedColorSemicolon(raw, i + 1);
          if (extended.color != null) {
            style = style.copyWith(underlineColor: extended.color);
          }
          i += extended.consumed;
          break;
        case 59:
          style = style.copyWith(clearUnderlineColor: true);
          break;
        default:
          style = _applyScalar(code, style);
      }
      i++;
    }

    return style;
  }

  AnsiStyle _applyScalar(int code, AnsiStyle style) {
    switch (code) {
      case 0:
        return AnsiStyle.defaultStyle;
      case 1:
        return style.copyWith(bold: true);
      case 2:
        return style.copyWith(dim: true);
      case 3:
        return style.copyWith(italic: true);
      case 7:
        return style.copyWith(inverse: true);
      case 9:
        return style.copyWith(strikethrough: true);
      case 21:
      case 22:
        return style.copyWith(bold: false, dim: false);
      case 23:
        return style.copyWith(italic: false);
      case 24:
        return style.copyWith(underline: false);
      case 27:
        return style.copyWith(inverse: false);
      case 29:
        return style.copyWith(strikethrough: false);
      case 30:
      case 31:
      case 32:
      case 33:
      case 34:
      case 35:
      case 36:
      case 37:
        return style.copyWith(foreground: standardColors[code - 30]);
      case 39:
        return style.copyWith(clearForeground: true);
      case 40:
      case 41:
      case 42:
      case 43:
      case 44:
      case 45:
      case 46:
      case 47:
        return style.copyWith(background: standardColors[code - 40]);
      case 49:
        return style.copyWith(clearBackground: true);
      case 90:
      case 91:
      case 92:
      case 93:
      case 94:
      case 95:
      case 96:
      case 97:
        return style.copyWith(foreground: brightColors[code - 90]);
      case 100:
      case 101:
      case 102:
      case 103:
      case 104:
      case 105:
      case 106:
      case 107:
        return style.copyWith(background: brightColors[code - 100]);
      default:
        return style;
    }
  }

  Color? _colorFromSubparams(List<String> sub) {
    if (sub.length < 3) return null;
    final mode = int.tryParse(sub[1]);
    if (mode == 5) {
      final index = int.tryParse(sub[2]);
      return index == null ? null : _get256Color(index);
    }
    if (mode == 2) {
      final List<String> rgb;
      if (sub.length >= 6) {
        rgb = sub.sublist(3, 6);
      } else if (sub.length == 5) {
        rgb = sub.sublist(2, 5);
      } else {
        return null;
      }
      return _rgb(rgb);
    }
    return null;
  }

  ({Color? color, int consumed}) _consumeExtendedColorSemicolon(
    List<String> raw,
    int start,
  ) {
    if (start >= raw.length) return (color: null, consumed: 0);
    final mode = int.tryParse(raw[start]);
    if (mode == 5) {
      if (start + 1 >= raw.length) return (color: null, consumed: 1);
      final index = int.tryParse(raw[start + 1]);
      return (color: index == null ? null : _get256Color(index), consumed: 2);
    }
    if (mode == 2) {
      final available = raw.length - start - 1;
      final count = available < 3 ? available : 3;
      final components = raw.sublist(start + 1, start + 1 + count);
      return (color: count == 3 ? _rgb(components) : null, consumed: 1 + count);
    }
    return (color: null, consumed: 0);
  }

  Color? _rgb(List<String> components) {
    if (components.length != 3) return null;
    final r = int.tryParse(components[0]);
    final g = int.tryParse(components[1]);
    final b = int.tryParse(components[2]);
    if (r == null || g == null || b == null) return null;
    return Color.fromARGB(
      255,
      r.clamp(0, 255),
      g.clamp(0, 255),
      b.clamp(0, 255),
    );
  }

  /// 256色パレットから色を取得
  Color _get256Color(int index) {
    if (index < 0 || index > 255) {
      return defaultForeground;
    }

    // 0-7: 標準色
    if (index < 8) {
      return standardColors[index];
    }

    // 8-15: 明るい色
    if (index < 16) {
      return brightColors[index - 8];
    }

    // 16-231: 6x6x6 カラーキューブ
    if (index < 232) {
      final n = index - 16;
      final r = (n ~/ 36) % 6;
      final g = (n ~/ 6) % 6;
      final b = n % 6;
      return Color.fromARGB(
        255,
        r > 0 ? (r * 40 + 55) : 0,
        g > 0 ? (g * 40 + 55) : 0,
        b > 0 ? (b * 40 + 55) : 0,
      );
    }

    // 232-255: グレースケール
    final gray = (index - 232) * 10 + 8;
    return Color.fromARGB(255, gray, gray, gray);
  }
}
