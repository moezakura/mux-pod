import 'dart:typed_data';

enum TmuxControlEvent { attached, output, tree, closed }

class KittyStream {
  KittyStream(String pane, this._emit, {this.onControlEvent})
    : _outputPrefix = _encodeOutputPrefix(pane);

  static const int _maxPngBytes = 8 * 1024 * 1024;
  static const int _maxPixels = 8000000;
  static const int _maxRecordBytes = 16 * 1024 * 1024;
  static const int _maxControlBytes = 4096;
  static const int _maxBase64Chars = ((_maxPngBytes + 2) ~/ 3) * 4;
  static const int _maxApcBytes = _maxControlBytes + 1 + _maxBase64Chars;

  final void Function(Map<String, String>, Uint8List) _emit;
  final Uint8List _outputPrefix;
  final void Function(TmuxControlEvent)? onControlEvent;

  final BytesBuilder _line = BytesBuilder();
  List<int> _lineHead = <int>[];
  int _lineLength = 0;
  bool _lineOverflow = false;

  final BytesBuilder _apc = BytesBuilder();
  final BytesBuilder _dcsHeader = BytesBuilder();
  int _apcLength = 0;
  int _dcsHeaderLength = 0;
  bool _apcOverflow = false;

  _OuterMode _outerMode = _OuterMode.normal;
  _InnerMode _innerMode = _InnerMode.normal;
  _Pending? _pending;

  void add(List<int> bytes) {
    var start = 0;
    final length = bytes.length;
    while (start < length) {
      var end = start;
      while (end < length && (bytes[end] & 0xff) != 0x0a) {
        end++;
      }
      _appendLineFragment(bytes, start, end - start);
      if (end == length) return;
      _finishLine();
      start = end + 1;
    }
  }

  static Uint8List _encodeOutputPrefix(String pane) {
    final normalized = pane.startsWith('%') ? pane : '%$pane';
    return Uint8List.fromList(<int>[
      ...'%output '.codeUnits,
      ...normalized.codeUnits,
      0x20,
    ]);
  }

  void _appendLineFragment(List<int> bytes, int start, int length) {
    if (length <= 0) return;
    final headRoom = _outputPrefix.length - _lineHead.length;
    if (headRoom > 0) {
      final count = length < headRoom ? length : headRoom;
      for (var i = 0; i < count; i++) {
        _lineHead.add(bytes[start + i] & 0xff);
      }
    }
    if (_lineOverflow) return;
    if (_lineLength + length > _maxRecordBytes) {
      _lineOverflow = true;
      _lineLength = 0;
      _line.clear();
      return;
    }
    if (bytes is Uint8List) {
      _line.add(Uint8List.sublistView(bytes, start, start + length));
    } else {
      final chunk = Uint8List(length);
      for (var i = 0; i < length; i++) {
        chunk[i] = bytes[start + i] & 0xff;
      }
      _line.add(chunk);
    }
    _lineLength += length;
  }

  void _finishLine() {
    final overflow = _lineOverflow;
    final head = _lineHead;
    _lineHead = <int>[];
    _lineOverflow = false;
    _lineLength = 0;
    if (overflow) {
      if (_headMatchesPrefix(head)) _resetForResync();
      return;
    }
    final line = _line.takeBytes();
    if (line.isEmpty) return;
    _handleRecord(line);
  }

  bool _headMatchesPrefix(List<int> head) {
    if (head.length < _outputPrefix.length) return false;
    for (var i = 0; i < _outputPrefix.length; i++) {
      if (head[i] != _outputPrefix[i]) return false;
    }
    return true;
  }

  void _handleRecord(Uint8List line) {
    // Inspect only the notification name, never decode the pane payload as text.
    if (onControlEvent != null &&
        line.length > 1 &&
        line[0] == 0x25 &&
        line[1] != 0x6f) {
      var end = 1;
      while (end < line.length && end < 32 && line[end] > 0x20) {
        end++;
      }
      switch (String.fromCharCodes(line, 0, end)) {
        case '%session-changed':
          onControlEvent!(TmuxControlEvent.attached);
        case '%exit':
          onControlEvent!(TmuxControlEvent.closed);
        case '%pane-mode-changed':
        case '%layout-change':
        case '%window-add':
        case '%window-close':
        case '%window-renamed':
        case '%window-pane-changed':
        case '%session-window-changed':
        case '%session-renamed':
        case '%sessions-changed':
        case '%unlinked-window-add':
        case '%unlinked-window-close':
        case '%unlinked-window-renamed':
          onControlEvent!(TmuxControlEvent.tree);
      }
      return;
    }
    if (line.length < _outputPrefix.length) return;
    for (var i = 0; i < _outputPrefix.length; i++) {
      if (line[i] != _outputPrefix[i]) return;
    }
    onControlEvent?.call(TmuxControlEvent.output);
    var i = _outputPrefix.length;
    while (i < line.length) {
      final b = line[i];
      if (b != 0x5c) {
        _feedOuterByte(b);
        i++;
        continue;
      }
      if (i + 3 < line.length) {
        final o1 = line[i + 1];
        final o2 = line[i + 2];
        final o3 = line[i + 3];
        if (_isOctal(o1) && _isOctal(o2) && _isOctal(o3)) {
          final value = ((o1 - 0x30) << 6) | ((o2 - 0x30) << 3) | (o3 - 0x30);
          if (value > 0xff) {
            _resetForResync();
            return;
          }
          _feedOuterByte(value);
          i += 4;
          continue;
        }
      }
      if (i + 1 < line.length && line[i + 1] == 0x5c) {
        _feedOuterByte(0x5c);
        i += 2;
        continue;
      }
      _resetForResync();
      return;
    }
  }

  static bool _isOctal(int b) => b >= 0x30 && b <= 0x37;

  void _resetForResync() {
    _abortPending();
    _discardApc();
    _dcsHeader.clear();
    _dcsHeaderLength = 0;
    _outerMode = _OuterMode.normal;
    _innerMode = _InnerMode.normal;
  }

  void _feedOuterByte(int b) {
    switch (_outerMode) {
      case _OuterMode.normal:
        if (b == 0x1b) _outerMode = _OuterMode.esc;
        break;
      case _OuterMode.esc:
        _afterOuterEsc(b);
        break;
      case _OuterMode.apcIntro:
        if (b == 0x47) {
          _beginApc();
          _outerMode = _OuterMode.apc;
        } else if (b == 0x1b) {
          _outerMode = _OuterMode.esc;
        } else {
          _outerMode = _OuterMode.normal;
        }
        break;
      case _OuterMode.apc:
        if (b == 0x1b) {
          _outerMode = _OuterMode.apcEsc;
        } else {
          _collectApcByte(b);
        }
        break;
      case _OuterMode.apcEsc:
        if (b == 0x5c) {
          _outerMode = _OuterMode.normal;
          _finishApc();
        } else {
          _discardApc(abort: true);
          _outerMode = _OuterMode.esc;
          _afterOuterEsc(b);
        }
        break;
      case _OuterMode.dcsHeader:
        if (b == 0x3b) {
          final header = _dcsHeader.takeBytes();
          _dcsHeaderLength = 0;
          if (header.length == 4 &&
              header[0] == 0x74 &&
              header[1] == 0x6d &&
              header[2] == 0x75 &&
              header[3] == 0x78) {
            _beginDcsPayload();
          } else {
            _outerMode = _OuterMode.dcsDiscard;
          }
        } else if (b == 0x1b) {
          _outerMode = _OuterMode.dcsHeaderEsc;
        } else if (_dcsHeaderLength >= 16) {
          _dcsHeader.clear();
          _dcsHeaderLength = 0;
          _outerMode = _OuterMode.dcsDiscard;
        } else {
          _dcsHeader.addByte(b);
          _dcsHeaderLength++;
        }
        break;
      case _OuterMode.dcsHeaderEsc:
        _dcsHeader.clear();
        _dcsHeaderLength = 0;
        if (b == 0x5c) {
          _outerMode = _OuterMode.normal;
        } else {
          _outerMode = _OuterMode.esc;
          _afterOuterEsc(b);
        }
        break;
      case _OuterMode.dcs:
        if (b == 0x1b) {
          _outerMode = _OuterMode.dcsEsc;
        } else {
          _feedInnerByte(b);
        }
        break;
      case _OuterMode.dcsEsc:
        if (b == 0x1b) {
          _feedInnerByte(0x1b);
          _outerMode = _OuterMode.dcs;
        } else if (b == 0x5c) {
          _endInner();
          _outerMode = _OuterMode.normal;
        } else {
          _endInner();
          _abortPending();
          _outerMode = _OuterMode.esc;
          _afterOuterEsc(b);
        }
        break;
      case _OuterMode.dcsDiscard:
        if (b == 0x1b) _outerMode = _OuterMode.dcsDiscardEsc;
        break;
      case _OuterMode.dcsDiscardEsc:
        if (b == 0x5c) {
          _outerMode = _OuterMode.normal;
        } else if (b == 0x1b) {
          _outerMode = _OuterMode.dcsDiscardEsc;
        } else {
          _outerMode = _OuterMode.esc;
          _afterOuterEsc(b);
        }
        break;
    }
  }

  void _afterOuterEsc(int b) {
    if (b == 0x5f) {
      _outerMode = _OuterMode.apcIntro;
    } else if (b == 0x50) {
      _dcsHeader.clear();
      _dcsHeaderLength = 0;
      _outerMode = _OuterMode.dcsHeader;
    } else if (b == 0x1b) {
      _outerMode = _OuterMode.esc;
    } else {
      _outerMode = _OuterMode.normal;
    }
  }

  void _beginDcsPayload() {
    _discardApc();
    _innerMode = _InnerMode.normal;
    _outerMode = _OuterMode.dcs;
  }

  void _feedInnerByte(int b) {
    switch (_innerMode) {
      case _InnerMode.normal:
        if (b == 0x1b) _innerMode = _InnerMode.esc;
        break;
      case _InnerMode.esc:
        _afterInnerEsc(b);
        break;
      case _InnerMode.apcIntro:
        if (b == 0x47) {
          _beginApc();
          _innerMode = _InnerMode.apc;
        } else if (b == 0x1b) {
          _innerMode = _InnerMode.esc;
        } else {
          _innerMode = _InnerMode.normal;
        }
        break;
      case _InnerMode.apc:
        if (b == 0x1b) {
          _innerMode = _InnerMode.apcEsc;
        } else {
          _collectApcByte(b);
        }
        break;
      case _InnerMode.apcEsc:
        if (b == 0x5c) {
          _innerMode = _InnerMode.normal;
          _finishApc();
        } else {
          _discardApc(abort: true);
          _afterInnerEsc(b);
        }
        break;
    }
  }

  void _afterInnerEsc(int b) {
    if (b == 0x5f) {
      _innerMode = _InnerMode.apcIntro;
    } else if (b == 0x1b) {
      _innerMode = _InnerMode.esc;
    } else {
      _innerMode = _InnerMode.normal;
    }
  }

  void _endInner() {
    if (_innerMode != _InnerMode.normal) {
      _discardApc();
      _abortPending();
    }
    _innerMode = _InnerMode.normal;
  }

  void _beginApc() {
    _apc.clear();
    _apcLength = 0;
    _apcOverflow = false;
  }

  void _discardApc({bool abort = false}) {
    final overflow = _apcOverflow;
    _apc.clear();
    _apcLength = 0;
    _apcOverflow = false;
    if (abort || overflow) _abortPending();
  }

  void _collectApcByte(int b) {
    if (_apcOverflow) return;
    if (_apcLength >= _maxApcBytes) {
      _apcOverflow = true;
      _apc.clear();
      _apcLength = 0;
      return;
    }
    _apc.addByte(b);
    _apcLength++;
  }

  void _finishApc() {
    final overflow = _apcOverflow;
    _apcOverflow = false;
    _apcLength = 0;
    if (overflow) {
      _apc.clear();
      _abortPending();
      return;
    }
    final command = _apc.takeBytes();
    _handleKittyCommand(command);
  }

  void _abortPending() {
    _pending?.payload.clear();
    _pending = null;
  }

  void _handleKittyCommand(Uint8List command) {
    final semi = command.indexOf(0x3b);
    final controlEnd = semi < 0 ? command.length : semi;
    final fields = <String, String>{};
    if (!_parseControl(command, controlEnd, fields) ||
        !_validateFields(fields)) {
      _abortPending();
      return;
    }
    final payloadStart = semi < 0 ? command.length : semi + 1;
    final hasSemi = semi >= 0;
    final hasAction = fields.containsKey('a');

    if (!hasAction && _isContinuationFields(fields)) {
      final pending = _pending;
      if (pending == null) return;
      _continuePending(pending, fields, command, payloadStart);
      return;
    }

    final action = fields['a'] ?? 't';
    if (action == 'q' && fields.containsKey('e')) return;
    if (_pending != null) _abortPending();

    switch (action) {
      case 't':
      case 'T':
        _handleTransmit(fields, action, command, payloadStart, hasSemi);
        break;
      case 'p':
        _handlePlacement(fields, command, payloadStart, hasSemi);
        break;
      case 'd':
        _handleDelete(fields, command, payloadStart, hasSemi);
        break;
      default:
        break;
    }
  }

  static bool _isContinuationFields(Map<String, String> fields) {
    for (final key in fields.keys) {
      if (key != 'm' && key != 'q') return false;
    }
    return true;
  }

  void _continuePending(
    _Pending pending,
    Map<String, String> fields,
    Uint8List command,
    int payloadStart,
  ) {
    final more = fields['m'] ?? '0';
    final payloadLength = command.length - payloadStart;
    if (payloadLength > 0) {
      if (pending.encodedLength + payloadLength > _maxBase64Chars ||
          !_validBase64Chars(command, payloadStart, command.length)) {
        _abortPending();
        return;
      }
      pending.payload.add(Uint8List.sublistView(command, payloadStart));
      pending.encodedLength += payloadLength;
    }
    if (more == '1') return;
    if (pending.encodedLength <= 0) {
      _abortPending();
      return;
    }
    _pending = null;
    _emitPng(pending.fields, pending.payload.takeBytes());
  }

  void _handleTransmit(
    Map<String, String> fields,
    String action,
    Uint8List command,
    int payloadStart,
    bool hasSemi,
  ) {
    if (fields['f'] != '100') return;
    final medium = fields['t'];
    if (medium != null && medium != 'd') return;
    if (fields.containsKey('o')) return;
    if (fields['U'] == '1' && !_hasVirtualPlacementGeometry(fields)) return;
    final more = fields['m'] ?? '0';
    if (!hasSemi && more != '1') return;
    final payloadLength = command.length - payloadStart;
    if (payloadLength > _maxBase64Chars) return;
    if (payloadLength > 0 &&
        !_validBase64Chars(command, payloadStart, command.length)) {
      return;
    }
    final outputFields = Map<String, String>.from(fields);
    outputFields['a'] = action;
    outputFields.remove('m');
    if (more == '1') {
      final pending = _Pending(outputFields, payloadLength);
      if (payloadLength > 0) {
        pending.payload.add(Uint8List.sublistView(command, payloadStart));
      }
      _pending = pending;
      return;
    }
    if (payloadLength <= 0) return;
    _emitPng(outputFields, Uint8List.sublistView(command, payloadStart));
  }

  void _handlePlacement(
    Map<String, String> fields,
    Uint8List command,
    int payloadStart,
    bool hasSemi,
  ) {
    if (fields['U'] != '1') return;
    if (!_hasVirtualPlacementGeometry(fields)) return;
    if (hasSemi && command.length > payloadStart) return;
    if (fields.containsKey('m') || fields.containsKey('o')) return;
    final medium = fields['t'];
    if (medium != null && medium != 'd') return;
    _emit(Map<String, String>.from(fields), Uint8List(0));
  }

  void _handleDelete(
    Map<String, String> fields,
    Uint8List command,
    int payloadStart,
    bool hasSemi,
  ) {
    if (hasSemi && command.length > payloadStart) return;
    if (fields.containsKey('m') || fields.containsKey('o')) return;
    final medium = fields['t'];
    if (medium != null && medium != 'd') return;
    _emit(Map<String, String>.from(fields), Uint8List(0));
  }

  static bool _hasVirtualPlacementGeometry(Map<String, String> fields) {
    final imageId = fields['i'];
    final columns = fields['c'];
    final rows = fields['r'];
    if (imageId == null || columns == null || rows == null) return false;
    final columnValue = _parseUInt32(columns);
    final rowValue = _parseUInt32(rows);
    return columnValue != null &&
        columnValue > 0 &&
        rowValue != null &&
        rowValue > 0;
  }

  void _emitPng(Map<String, String> fields, Uint8List encoded) {
    final png = _decodeBase64(encoded);
    if (png == null || png.length > _maxPngBytes) return;
    if (!_hasAllowedPngHeader(png)) return;
    _emit(Map<String, String>.from(fields), png);
  }

  static bool _parseControl(
    Uint8List bytes,
    int controlEnd,
    Map<String, String> out,
  ) {
    if (controlEnd <= 0 || controlEnd > _maxControlBytes) return false;
    var start = 0;
    for (var i = 0; i <= controlEnd; i++) {
      if (i != controlEnd && bytes[i] != 0x2c) continue;
      if (i == start) return false;
      final equals = start + 1;
      if (equals >= i || bytes[equals] != 0x3d) return false;
      final keyCode = bytes[start];
      if (!_isAsciiLetter(keyCode)) return false;
      final key = String.fromCharCode(keyCode);
      if (out.containsKey(key)) return false;
      final valueStart = equals + 1;
      if (valueStart >= i) return false;
      for (var j = valueStart; j < i; j++) {
        final b = bytes[j];
        if (b < 0x21 || b > 0x7e || b == 0x3d) return false;
      }
      out[key] = String.fromCharCodes(
        Uint8List.sublistView(bytes, valueStart, i),
      );
      start = i + 1;
    }
    return true;
  }

  static bool _isAsciiLetter(int b) =>
      (b >= 0x41 && b <= 0x5a) || (b >= 0x61 && b <= 0x7a);

  static bool _validateFields(Map<String, String> fields) {
    if (fields.containsKey('i') && fields.containsKey('I')) return false;
    final action = fields['a'];
    if (action != null && !_isActionChar(action)) return false;
    if (fields.containsKey('e') && (action ?? 't') != 'q') return false;
    final deleteKind = fields['d'];
    if (deleteKind != null && !_isDeleteKind(deleteKind)) return false;
    final feature = fields['e'];
    if (feature != null && !_isActionChar(feature)) return false;
    final medium = fields['t'];
    if (medium != null && !_isMedia(medium)) return false;
    final compression = fields['o'];
    if (compression != null && compression != 'z') return false;
    final format = fields['f'];
    if (format != null) {
      final value = _parseUInt32(format);
      if (value != 8 &&
          value != 16 &&
          value != 24 &&
          value != 32 &&
          value != 100) {
        return false;
      }
    }
    final more = fields['m'];
    if (more != null && more != '0' && more != '1') return false;
    final quiet = fields['q'];
    if (quiet != null && quiet != '0' && quiet != '1' && quiet != '2') {
      return false;
    }
    for (final key in _unsignedKeys) {
      final raw = fields[key];
      if (raw == null) continue;
      final value = _parseUInt32(raw);
      if (value == null) return false;
      if ((key == 'i' || key == 'I') && value == 0) return false;
      if (key == 'U' && value > 1) return false;
      if (key == 'C' && value > 1) return false;
    }
    for (final key in _signedKeys) {
      final raw = fields[key];
      if (raw != null && _parseSInt32(raw) == null) return false;
    }
    return true;
  }

  static const Set<String> _unsignedKeys = <String>{
    'f',
    's',
    'v',
    'S',
    'O',
    'i',
    'I',
    'p',
    'N',
    'c',
    'r',
    'C',
    'U',
    'x',
    'y',
    'w',
    'h',
    'P',
    'Q',
    'X',
    'Y',
  };

  static const Set<String> _signedKeys = <String>{'z', 'H', 'V'};

  static bool _isActionChar(String value) {
    if (value.length != 1) return false;
    final c = value.codeUnitAt(0);
    return c == 0x61 ||
        c == 0x63 ||
        c == 0x64 ||
        c == 0x66 ||
        c == 0x70 ||
        c == 0x71 ||
        c == 0x74 ||
        c == 0x54;
  }

  static bool _isDeleteKind(String value) {
    if (value.length != 1) return false;
    return 'aAcCfFnNiIpPqQrRxXyYzZ'.contains(value);
  }

  static bool _isMedia(String value) {
    if (value.length != 1) return false;
    return 'dfts'.contains(value);
  }

  static int? _parseUInt32(String value) {
    if (value.isEmpty) return null;
    var result = 0;
    for (final code in value.codeUnits) {
      if (code < 0x30 || code > 0x39) return null;
      if (result > 0xffffffff ~/ 10) return null;
      result = result * 10 + (code - 0x30);
      if (result > 0xffffffff) return null;
    }
    return result;
  }

  static int? _parseSInt32(String value) {
    if (value.isEmpty) return null;
    var index = 0;
    var negative = false;
    if (value.codeUnitAt(0) == 0x2d) {
      if (value.length == 1) return null;
      negative = true;
      index = 1;
    }
    var result = 0;
    for (; index < value.length; index++) {
      final code = value.codeUnitAt(index);
      if (code < 0x30 || code > 0x39) return null;
      if (result > 0x80000000 ~/ 10) return null;
      result = result * 10 + (code - 0x30);
      if (result > 0x80000000) return null;
    }
    if (negative) return -result;
    if (result > 0x7fffffff) return null;
    return result;
  }

  static bool _validBase64Chars(Uint8List bytes, int start, int end) {
    for (var i = start; i < end; i++) {
      final b = bytes[i];
      if (_base64Value(b) < 0 && b != 0x3d) return false;
    }
    return true;
  }

  static int _base64Value(int b) {
    if (b >= 0x41 && b <= 0x5a) return b - 0x41;
    if (b >= 0x61 && b <= 0x7a) return b - 0x61 + 26;
    if (b >= 0x30 && b <= 0x39) return b - 0x30 + 52;
    if (b == 0x2b) return 62;
    if (b == 0x2f) return 63;
    return -1;
  }

  static Uint8List? _decodeBase64(Uint8List input) {
    if (input.isEmpty || input.length % 4 != 0) return null;
    var padding = 0;
    if (input[input.length - 1] == 0x3d) {
      padding++;
      if (input.length >= 2 && input[input.length - 2] == 0x3d) {
        padding++;
      }
    }
    final dataEnd = input.length - padding;
    if (dataEnd <= 0) return null;
    for (var i = 0; i < dataEnd; i++) {
      if (_base64Value(input[i]) < 0) return null;
    }
    for (var i = dataEnd; i < input.length; i++) {
      if (input[i] != 0x3d) return null;
    }
    if (padding == 1 && (_base64Value(input[dataEnd - 1]) & 0x03) != 0) {
      return null;
    }
    if (padding == 2 && (_base64Value(input[dataEnd - 1]) & 0x0f) != 0) {
      return null;
    }
    final outputLength = (input.length ~/ 4) * 3 - padding;
    if (outputLength > _maxPngBytes) return null;
    final output = Uint8List(outputLength);
    var outIndex = 0;
    for (var i = 0; i < input.length; i += 4) {
      final v0 = _base64Value(input[i]);
      final v1 = _base64Value(input[i + 1]);
      final v2 = input[i + 2] == 0x3d ? 0 : _base64Value(input[i + 2]);
      final v3 = input[i + 3] == 0x3d ? 0 : _base64Value(input[i + 3]);
      if (v0 < 0 || v1 < 0 || v2 < 0 || v3 < 0) return null;
      if (outIndex < outputLength) {
        output[outIndex++] = (v0 << 2) | (v1 >> 4);
      }
      if (outIndex < outputLength) {
        output[outIndex++] = ((v1 & 0x0f) << 4) | (v2 >> 2);
      }
      if (outIndex < outputLength) {
        output[outIndex++] = ((v2 & 0x03) << 6) | v3;
      }
    }
    return output;
  }

  static bool _hasAllowedPngHeader(Uint8List bytes) {
    if (bytes.length < 24) return false;
    if (bytes[0] != 0x89 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x4e ||
        bytes[3] != 0x47 ||
        bytes[4] != 0x0d ||
        bytes[5] != 0x0a ||
        bytes[6] != 0x1a ||
        bytes[7] != 0x0a) {
      return false;
    }
    if (bytes[8] != 0 || bytes[9] != 0 || bytes[10] != 0 || bytes[11] != 13) {
      return false;
    }
    if (bytes[12] != 0x49 ||
        bytes[13] != 0x48 ||
        bytes[14] != 0x44 ||
        bytes[15] != 0x52) {
      return false;
    }
    final width = _readUInt32(bytes, 16);
    final height = _readUInt32(bytes, 20);
    if (width == 0 || height == 0) return false;
    return width <= _maxPixels ~/ height;
  }

  static int _readUInt32(Uint8List bytes, int offset) {
    return (bytes[offset] << 24) |
        (bytes[offset + 1] << 16) |
        (bytes[offset + 2] << 8) |
        bytes[offset + 3];
  }
}

enum _OuterMode {
  normal,
  esc,
  apcIntro,
  apc,
  apcEsc,
  dcsHeader,
  dcsHeaderEsc,
  dcs,
  dcsEsc,
  dcsDiscard,
  dcsDiscardEsc,
}

enum _InnerMode { normal, esc, apcIntro, apc, apcEsc }

class _Pending {
  _Pending(this.fields, this.encodedLength);

  final Map<String, String> fields;
  final BytesBuilder payload = BytesBuilder();
  int encodedLength;
}
