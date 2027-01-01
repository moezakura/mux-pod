import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_muxpod/providers/settings_platform_applier.dart';
import 'package:flutter_test/flutter_test.dart';

DisplayMode _mode(int id, int width, int height, double rate) =>
    DisplayMode(id: id, width: width, height: height, refreshRate: rate);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const modes = [
    DisplayMode(id: 0, width: 0, height: 0, refreshRate: 0),
    DisplayMode(id: 1, width: 1080, height: 2400, refreshRate: 120),
    DisplayMode(id: 2, width: 1080, height: 2400, refreshRate: 90),
    DisplayMode(id: 3, width: 1080, height: 2400, refreshRate: 60),
    DisplayMode(id: 4, width: 720, height: 1600, refreshRate: 90),
  ];
  const active = DisplayMode(
    id: 1,
    width: 1080,
    height: 2400,
    refreshRate: 120,
  );

  ({SettingsPlatformApplier applier, List<DisplayMode> selected}) build({
    List<DisplayMode> supported = modes,
    DisplayMode activeMode = active,
    bool android = true,
    bool throwOnSet = false,
  }) {
    final selected = <DisplayMode>[];
    final applier = SettingsPlatformApplier(
      isAndroid: () => android,
      supportedModes: () async => supported,
      activeMode: () async => activeMode,
      setPreferredMode: (mode) async {
        if (throwOnSet) throw StateError('display unavailable');
        selected.add(mode);
      },
    );
    return (applier: applier, selected: selected);
  }

  test(
    'auto restores system default instead of forcing high refresh',
    () async {
      final f = build();
      await f.applier.applyRefreshRate('auto');
      expect(f.selected, [DisplayMode.auto]);
    },
  );

  test('unparseable value restores system default', () async {
    final f = build();
    await f.applier.applyRefreshRate('not-a-number');
    expect(f.selected, [DisplayMode.auto]);
  });

  test(
    'explicit cap picks highest same-resolution mode at or below cap',
    () async {
      final f = build();
      await f.applier.applyRefreshRate('90');
      expect(f.selected.single.id, 2);
    },
  );

  test('explicit cap selects 60 mode below a higher available mode', () async {
    final f = build();
    await f.applier.applyRefreshRate('60');
    expect(f.selected.single.id, 3);
  });

  test(
    'falls back to other resolutions when active has no mode under cap',
    () async {
      final f = build(
        activeMode: _mode(9, 1440, 3200, 120),
        supported: const [
          DisplayMode(id: 9, width: 1440, height: 3200, refreshRate: 120),
          DisplayMode(id: 4, width: 720, height: 1600, refreshRate: 90),
        ],
      );
      await f.applier.applyRefreshRate('90');
      expect(f.selected.single.id, 4);
    },
  );

  test('keeps current mode when no supported mode is under cap', () async {
    final f = build();
    await f.applier.applyRefreshRate('30');
    expect(f.selected, isEmpty);
  });

  test('non-Android platform is a no-op', () async {
    final f = build(android: false);
    await f.applier.applyRefreshRate('60');
    await f.applier.applyRefreshRate('auto');
    expect(f.selected, isEmpty);
  });

  test('platform errors are swallowed', () async {
    final f = build(throwOnSet: true);
    await expectLater(f.applier.applyRefreshRate('90'), completes);
  });
}
