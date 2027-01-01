import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/file_browser_provider.dart';
import 'package:flutter_muxpod/screens/file_browser/file_browser_dialogs.dart';
import 'package:flutter_muxpod/screens/file_browser/widgets/path_bar.dart';
import 'package:flutter_muxpod/services/sftp/file_entry.dart';

import '../../helpers/fake_file_browser_notifier.dart';

class _RecordingFileBrowserNotifier extends FakeFileBrowserNotifier {
  _RecordingFileBrowserNotifier() : super(entries: const []);

  final List<(FileEntry, String)> renameCalls = [];
  final List<String> createDirectoryCalls = [];

  @override
  Future<bool> rename(FileEntry entry, String newName) async {
    renameCalls.add((entry, newName));
    return true;
  }

  @override
  Future<bool> createDirectory(String name) async {
    createDirectoryCalls.add(name);
    return true;
  }
}

FileEntry _file(String name) => FileEntry(
  name: name,
  fullPath: '/home/user/$name',
  isDirectory: false,
  size: 10,
);

Future<void> _pumpDialogs(
  WidgetTester tester,
  _RecordingFileBrowserNotifier notifier,
  FileEntry entry,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fileBrowserProvider.overrideWith(() => notifier)],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => showRenameDialog(context, ref, entry),
                    child: const Text('rename'),
                  ),
                  TextButton(
                    onPressed: () => showCreateDirectoryDialog(context, ref),
                    child: const Text('mkdir'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _submitDialog(WidgetTester tester, String doneLabel) async {
  await tester.tap(find.text(doneLabel));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('rename dialog', () {
    testWidgets('未編集の前後空白付き名前ではリネームしない', (tester) async {
      final notifier = _RecordingFileBrowserNotifier();
      final entry = _file(' report.txt');
      await _pumpDialogs(tester, notifier, entry);

      await tester.tap(find.text('rename'));
      await tester.pumpAndSettle();
      await _submitDialog(tester, 'Change');

      expect(notifier.renameCalls, isEmpty);
    });

    testWidgets('有効な前後空白を保ったままリネームする', (tester) async {
      final notifier = _RecordingFileBrowserNotifier();
      final entry = _file('report.txt');
      await _pumpDialogs(tester, notifier, entry);

      await tester.tap(find.text('rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  renamed file.txt  ');
      await _submitDialog(tester, 'Change');

      expect(notifier.renameCalls, [(entry, '  renamed file.txt  ')]);
    });

    testWidgets('空白のみはリネームしない', (tester) async {
      final notifier = _RecordingFileBrowserNotifier();
      await _pumpDialogs(tester, notifier, _file('report.txt'));

      await tester.tap(find.text('rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '   ');
      await _submitDialog(tester, 'Change');

      expect(notifier.renameCalls, isEmpty);
    });
  });

  group('create directory dialog', () {
    testWidgets('前後空白を保ったまま作成する', (tester) async {
      final notifier = _RecordingFileBrowserNotifier();
      await _pumpDialogs(tester, notifier, _file('report.txt'));

      await tester.tap(find.text('mkdir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  New Folder  ');
      await _submitDialog(tester, 'Create');

      expect(notifier.createDirectoryCalls, ['  New Folder  ']);
    });

    testWidgets('空白のみは作成しない', (tester) async {
      final notifier = _RecordingFileBrowserNotifier();
      await _pumpDialogs(tester, notifier, _file('report.txt'));

      await tester.tap(find.text('mkdir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '   ');
      await _submitDialog(tester, 'Create');

      expect(notifier.createDirectoryCalls, isEmpty);
    });
  });

  group('PathBar', () {
    Future<List<String>> pumpPathBar(
      WidgetTester tester, {
      String currentPath = '/home/user/docs',
    }) async {
      final selected = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PathBar(
              currentPath: currentPath,
              onPathSelected: selected.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return selected;
    }

    testWidgets('前後空白を保ったパスを選択する', (tester) async {
      final selected = await pumpPathBar(tester);

      await tester.tap(find.byTooltip('Edit path'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        '/home/user/ spaced path ',
      );
      await tester.tap(find.byTooltip('Open'));
      await tester.pumpAndSettle();

      expect(selected, ['/home/user/ spaced path ']);
    });

    testWidgets('空白のみのパスは無視する', (tester) async {
      final selected = await pumpPathBar(tester);

      await tester.tap(find.byTooltip('Edit path'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.byTooltip('Open'));
      await tester.pumpAndSettle();

      expect(selected, isEmpty);
    });

    testWidgets('未編集のパスは再選択しない', (tester) async {
      final selected = await pumpPathBar(tester);

      await tester.tap(find.byTooltip('Edit path'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open'));
      await tester.pumpAndSettle();

      expect(selected, isEmpty);
    });
  });
}
