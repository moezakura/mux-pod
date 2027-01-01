import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_muxpod/services/tmux/kitty_stream.dart';
import 'package:flutter_test/flutter_test.dart';

final Uint8List kPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _Event {
  _Event(this.fields, this.bytes);

  final Map<String, String> fields;
  final Uint8List bytes;
}

class _Harness {
  _Harness([String pane = '%0']) {
    stream = KittyStream(pane, (fields, bytes) {
      events.add(_Event(Map.of(fields), bytes));
    });
  }

  final List<_Event> events = <_Event>[];
  late final KittyStream stream;

  void clear() => events.clear();
}

Uint8List _kitty(String control, [String? payload]) {
  final out = <int>[...'\x1b_G$control'.codeUnits];
  if (payload != null) {
    out.add(0x3b);
    out.addAll(payload.codeUnits);
  }
  out.addAll(<int>[0x1b, 0x5c]);
  return Uint8List.fromList(out);
}

Uint8List _tmuxWrap(List<int> inner) {
  final out = <int>[0x1b, 0x50, ...'tmux;'.codeUnits];
  for (final b in inner) {
    if (b == 0x1b) out.add(0x1b);
    out.add(b);
  }
  out.addAll(<int>[0x1b, 0x5c]);
  return Uint8List.fromList(out);
}

List<int> _escapeOutput(List<int> data) {
  final out = <int>[];
  for (final b in data) {
    if (b < 0x20 || b == 0x5c) {
      out.add(0x5c);
      out.addAll(b.toRadixString(8).padLeft(3, '0').codeUnits);
    } else {
      out.add(b);
    }
  }
  return out;
}

Uint8List _record(String pane, List<int> terminalBytes) {
  return Uint8List.fromList(<int>[
    ...'\x25output '.codeUnits,
    ...pane.codeUnits,
    0x20,
    ..._escapeOutput(terminalBytes),
    0x0a,
  ]);
}

Uint8List _fakePng(int width, int height) {
  final bytes = <int>[
    0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
    0, 0, 0, 13,
    0x49, 0x48, 0x44, 0x52,
    (width >> 24) & 0xff,
    (width >> 16) & 0xff,
    (width >> 8) & 0xff,
    width & 0xff,
    (height >> 24) & 0xff,
    (height >> 16) & 0xff,
    (height >> 8) & 0xff,
    height & 0xff,
    8, 6, 0, 0, 0,
    0, 0, 0, 0,
  ];
  return Uint8List.fromList(bytes);
}

void _expectPngEvent(_Event event, {String action = 'T', String? id}) {
  expect(event.fields['a'], action);
  if (id != null) expect(event.fields['i'], id);
  expect(event.bytes, kPng);
}

void main() {
  group('KittyStream', () {
    test('decodes a raw and a tmux-wrapped PNG packet', () {
      final encoded = base64Encode(kPng);
      final raw = _kitty('a=t,f=100,i=7', encoded);
      final wrapped = _tmuxWrap(_kitty('a=T,f=100,i=8', encoded));

      final harness = _Harness();
      harness.stream.add(_record('%0', raw));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, action: 't', id: '7');

      harness.clear();
      harness.stream.add(_record('%0', wrapped));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '8');
      expect(harness.events.single.fields['f'], '100');
    });

    test('splits a wrapped packet at every byte', () {
      final encoded = base64Encode(kPng);
      final wrapped = _tmuxWrap(_kitty('a=T,f=100,i=1', encoded));
      final record = _record('%0', wrapped);
      final harness = _Harness();

      for (var cut = 1; cut < record.length; cut++) {
        harness.clear();
        harness.stream.add(Uint8List.sublistView(record, 0, cut));
        harness.stream.add(Uint8List.sublistView(record, cut));
        expect(harness.events, hasLength(1), reason: 'cut $cut');
        _expectPngEvent(harness.events.single, id: '1');
      }

      harness.clear();
      for (var i = 0; i < record.length; i++) {
        harness.stream.add(<int>[record[i]]);
      }
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '1');
    });

    test('reassembles wrapped and raw packets across records', () {
      final encoded = base64Encode(kPng);
      final wrapped = _tmuxWrap(_kitty('a=T,f=100,i=2', encoded));
      final harness = _Harness();

      for (var cut = 1; cut < wrapped.length; cut++) {
        harness.clear();
        harness.stream.add(_record('%0', wrapped.sublist(0, cut)));
        harness.stream.add(_record('%0', wrapped.sublist(cut)));
        expect(harness.events, hasLength(1), reason: 'wrapped cut $cut');
        _expectPngEvent(harness.events.single, id: '2');
      }

      final raw = _kitty('a=t,f=100,i=3', encoded);
      for (var cut = 1; cut < raw.length; cut++) {
        harness.clear();
        harness.stream.add(_record('%0', raw.sublist(0, cut)));
        harness.stream.add(_record('%0', raw.sublist(cut)));
        expect(harness.events, hasLength(1), reason: 'raw cut $cut');
        _expectPngEvent(harness.events.single, action: 't', id: '3');
      }
    });

    test('assembles continuation chunks and ignores stray continuations', () {
      final encoded = base64Encode(kPng);
      final first = encoded.substring(0, 32);
      final middle = encoded.substring(32, 64);
      final last = encoded.substring(64);
      final harness = _Harness();

      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,i=9,m=1', first)),
      );
      expect(harness.events, isEmpty);
      harness.stream.add(_record('%0', _kitty('m=1', middle)));
      expect(harness.events, isEmpty);
      harness.stream.add(
        _record('%0', _tmuxWrap(_kitty('m=0', last))),
      );
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '9');
      expect(harness.events.single.fields.containsKey('m'), isFalse);

      harness.clear();
      harness.stream.add(_record('%0', _kitty('m=0', encoded)));
      harness.stream.add(_record('%0', _kitty('m=1', first)));
      expect(harness.events, isEmpty);

      harness.clear();
      harness.stream.add(_record('%0', _kitty('a=t,f=100,i=10,m=1', first)));
      harness.stream.add(_record('%0', _kitty('m=1', middle)));
      harness.stream.add(_record('%0', _kitty('m=1', last)));
      harness.stream.add(_record('%0', _kitty('m=0')));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, action: 't', id: '10');

      harness.clear();
      harness.stream.add(_record('%0', _kitty('a=T,f=100,i=11,m=1')));
      harness.stream.add(_record('%0', _kitty('m=1', first)));
      harness.stream.add(_record('%0', _kitty('m=1', middle)));
      harness.stream.add(_record('%0', _kitty('m=1', last)));
      harness.stream.add(_record('%0', _kitty('m=0')));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '11');
    });

    test('discards malformed continuations and recovers', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();

      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,i=1,m=1', encoded.substring(0, 16))),
      );
      harness.stream.add(
        _record('%0', _kitty('m=1,i=1', encoded.substring(16, 32))),
      );
      harness.stream.add(
        _record('%0', _kitty('m=0', encoded.substring(32))),
      );
      expect(harness.events, isEmpty);

      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,i=2,m=1', encoded.substring(0, 16))),
      );
      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,i=3', encoded)),
      );
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '3');

      harness.clear();
      harness.stream.add(
        _record('%0', _kitty('m=0', encoded)),
      );
      expect(harness.events, isEmpty);
    });

    test('bounds partial transfers and resumes after overflow', () {
      final encoded = base64Encode(kPng);
      final maxEncoded = ((8 * 1024 * 1024 + 2) ~/ 3) * 4;
      final chunk = 'A' * (256 * 1024);
      final harness = _Harness();

      harness.stream.add(_record('%0', _kitty('a=T,f=100,i=1,m=1', 'AAAA')));
      var sent = 4;
      while (sent <= maxEncoded) {
        harness.stream.add(_record('%0', _kitty('m=1', chunk)));
        sent += chunk.length;
      }
      harness.stream.add(_record('%0', _kitty('m=0', encoded)));
      expect(harness.events, isEmpty);

      harness.stream.add(_record('%0', _kitty('a=T,f=100,i=2', encoded)));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '2');
    });

    test('ignores other panes, notifications and ordinary text', () {
      final encoded = base64Encode(kPng);
      final wrapped = _tmuxWrap(_kitty('a=T,f=100,i=5', encoded));
      final harness = _Harness();

      harness.stream.add(Uint8List.fromList('%begin 1 2 3\n'.codeUnits));
      harness.stream.add(
        Uint8List.fromList('%window-add @1\n'.codeUnits),
      );
      harness.stream.add(_record('%1', wrapped));
      harness.stream.add(
        _record('%0', '\x1b[31mhello\x1b[0m'.codeUnits),
      );
      expect(harness.events, isEmpty);

      harness.stream.add(_record('%0', _kitty('a=T,f=100,i=6', encoded)));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '6');
    });

    test('accepts numeric pane and ignores wrong-pane fragments', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness('4');

      harness.stream.add(
        _record('%4', _kitty('a=T,f=100,i=1,m=1', encoded.substring(0, 32))),
      );
      harness.stream.add(_record('%5', _kitty('a=T,f=100,i=9', encoded)));
      harness.stream.add(_record('%4', _kitty('m=0', encoded.substring(32))));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '1');
    });

    test('rejects malformed packets and recovers at the next command', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();

      final malformed = <Uint8List>[
        _kitty('a=T,f=100,i=1', 'not*base64'),
        _kitty('a=T,f=100,i=1', 'A==='),
        _kitty('a=T,f=100,i=1', 'AAAA='),
        _kitty('a=T,f=,i=1', encoded),
        _kitty('a=T,f=100,f=100;i=1', encoded),
        _kitty('a=T,f=100,i=1,i=2', encoded),
        _kitty('a=T,f=100,i=0', encoded),
        _kitty('a=T,f=100,i=1', base64Encode('not a png'.codeUnits)),
        _kitty('a=T,f=100,i=1', base64Encode(_fakePng(0, 10))),
        _kitty('a=T,f=100,i=1', base64Encode(_fakePng(10, 0))),
        _kitty('a=T,f=100,i=1', base64Encode(_fakePng(3000, 3000))),
        _kitty('a=Z,f=100,i=1', encoded),
        _kitty('a=T,f=100,i=99999999999', encoded),
        _kitty('a=T,f=100,i=abc', encoded),
        _kitty('a=T,f=100,i=1,m=2', encoded),
        _kitty('a=T,f=100,i=1,q=3', encoded),
        _kitty('a=T,f=100,i=1,U=2', encoded),
      ];
      for (final packet in malformed) {
        harness.stream.add(_record('%0', packet));
      }
      expect(harness.events, isEmpty);

      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,i=10', encoded)),
      );
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '10');
    });

    test('resynchronizes after truncated APC and malformed DCS', () {
      final encoded = base64Encode(kPng);
      final valid = _kitty('a=T,f=100,i=11', encoded);
      final truncated = _kitty('a=T,f=100,i=1', 'AAAA');
      final truncatedNoEnd = truncated.sublist(0, truncated.length - 2);
      final harness = _Harness();

      harness.stream.add(
        _record('%0', <int>[...truncatedNoEnd, ...valid]),
      );
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '11');

      harness.clear();
      final notTmux = Uint8List.fromList(
        <int>[0x1b, 0x50, ...'foo;'.codeUnits, 0x1b, 0x5c],
      );
      harness.stream.add(_record('%0', <int>[...notTmux, ...valid]));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '11');
    });

    test('ignores malformed control escapes and recovers', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();
      final broken = Uint8List.fromList(<int>[
        ...'%output %0 '.codeUnits,
        0x5c, 0x31, 0x32, 0x78,
        0x0a,
      ]);

      harness.stream.add(broken);
      expect(harness.events, isEmpty);

      harness.stream.add(_record('%0', _kitty('a=T,f=100,i=12', encoded)));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '12');
    });

    test('rejects file, shared-memory and compressed packets', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();
      final rejected = <Uint8List>[
        _kitty('a=T,f=100,t=f,i=1', encoded),
        _kitty('a=T,f=100,t=t,i=1', encoded),
        _kitty('a=T,f=100,t=s,i=1', encoded),
        _kitty('a=T,f=100,o=z,i=1', encoded),
        _kitty('a=T,f=32,i=1', encoded),
        _kitty('a=T,i=1', encoded),
        _kitty('a=T,f=100,i=1', base64Encode('/etc/passwd'.codeUnits)),
      ];
      for (final packet in rejected) {
        harness.stream.add(_record('%0', packet));
      }
      expect(harness.events, isEmpty);

      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,t=d,i=1', encoded)),
      );
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '1');
    });

    test('emits placement and delete events with empty bytes', () {
      final harness = _Harness();

      final placement = _kitty('a=p,U=1,i=4,p=5,c=10,r=6');
      harness.stream.add(_record('%0', _tmuxWrap(placement)));
      expect(harness.events, hasLength(1));
      expect(harness.events.single.fields, <String, String>{
        'a': 'p',
        'U': '1',
        'i': '4',
        'p': '5',
        'c': '10',
        'r': '6',
      });
      expect(harness.events.single.bytes, isEmpty);

      harness.clear();
      final delete = _kitty('a=d,d=i,i=4,p=5');
      harness.stream.add(_record('%0', delete));
      expect(harness.events, hasLength(1));
      expect(harness.events.single.fields, <String, String>{
        'a': 'd',
        'd': 'i',
        'i': '4',
        'p': '5',
      });
      expect(harness.events.single.bytes, isEmpty);

      harness.clear();
      harness.stream.add(_record('%0', _kitty('a=d')));
      expect(harness.events, hasLength(1));
      expect(harness.events.single.fields['a'], 'd');
      expect(harness.events.single.bytes, isEmpty);
    });

    test('rejects unsupported or malformed placements and deletes', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();
      final rejected = <Uint8List>[
        _kitty('a=p,i=4,p=5,c=10,r=6'),
        _kitty('a=p,U=0,i=4,p=5,c=10,r=6'),
        _kitty('a=p,U=1,p=5,c=10,r=6'),
        _kitty('a=p,U=1,i=4,p=5,c=10'),
        _kitty('a=p,U=1,i=4,p=5,c=0,r=6'),
        _kitty('a=p,U=1,i=4,p=5,c=10,r=6', encoded),
        _kitty('a=d,d=i,i=abc'),
        _kitty('a=d,d=i,i=4', encoded),
        _kitty('a=d,m=0,d=i,i=4'),
      ];
      for (final packet in rejected) {
        harness.stream.add(_record('%0', packet));
      }
      expect(harness.events, isEmpty);
    });

    test('deletion aborts a pending transfer', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();

      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,i=1,m=1', encoded.substring(0, 32))),
      );
      harness.stream.add(_record('%0', _kitty('a=d,d=i,i=1')));
      harness.stream.add(_record('%0', _kitty('m=0', encoded.substring(32))));
      expect(harness.events, hasLength(1));
      expect(harness.events.single.fields['a'], 'd');
      expect(harness.events.single.bytes, isEmpty);
    });

    test('combined virtual transmission keeps placement fields', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();
      final command = _kitty(
        'a=T,f=100,U=1,i=21,p=3,c=8,r=4',
        encoded,
      );
      harness.stream.add(_record('%0', command));
      expect(harness.events, hasLength(1));
      final event = harness.events.single;
      expect(event.fields['a'], 'T');
      expect(event.fields['U'], '1');
      expect(event.fields['i'], '21');
      expect(event.fields['p'], '3');
      expect(event.fields['c'], '8');
      expect(event.fields['r'], '4');
      expect(event.bytes, kPng);
    });

    test('mixed raw, wrapped, placement and delete in one record', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();
      final streamBytes = <int>[
        ..._kitty('a=T,f=100,i=1', encoded),
        ...'\x1b[0mtext'.codeUnits,
        ..._tmuxWrap(_kitty('a=p,U=1,i=1,p=1,c=2,r=2')),
        ..._kitty('a=d,d=i,i=1'),
      ];
      harness.stream.add(_record('%0', streamBytes));
      expect(harness.events, hasLength(3));
      _expectPngEvent(harness.events[0], id: '1');
      expect(harness.events[1].fields['a'], 'p');
      expect(harness.events[1].bytes, isEmpty);
      expect(harness.events[2].fields['a'], 'd');
      expect(harness.events[2].bytes, isEmpty);
    });

    test('feature query does not disturb a pending transfer', () {
      final encoded = base64Encode(kPng);
      final harness = _Harness();

      harness.stream.add(
        _record('%0', _kitty('a=T,f=100,i=1,m=1', encoded.substring(0, 32))),
      );
      harness.stream.add(
        _record('%0', _kitty('a=q,i=1,e=T,U=1')),
      );
      harness.stream.add(_record('%0', _kitty('m=0', encoded.substring(32))));
      expect(harness.events, hasLength(1));
      _expectPngEvent(harness.events.single, id: '1');
    });
  });
}
