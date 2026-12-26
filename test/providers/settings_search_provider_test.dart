// 設定検索 Provider（settings_search_provider.dart）の単体テスト。
//
// 純 Dart + ProviderContainer（ウィジェットなし）。settingsSearchIndexProvider は
// settingsProvider.language のみ watch するため、SharedPreferences をモックして
// ProviderContainer で直接検証する。
//
// 検証対象（計画 §L3 P2-C6）:
// - 大小文字 contains / title・description・カテゴリ名・値ラベル
// - 言語横断（ja index で 'font'・en index で「フォント」・'system' でも en/ja 両ヒット）
// - ランキング（現在ロケール優先・カテゴリ順・order）
// - 言語切替で再構築（language のみ watch・クエリ/トグルでは再構築されない）
// - クエリ保持（非 autoDispose）
// - 空クエリ空リスト / ゲート項目（Overlay Position）ヒット
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_muxpod/l10n/l10n_lookup.dart';
import 'package:flutter_muxpod/providers/settings_provider.dart';
import 'package:flutter_muxpod/screens/settings/search/settings_search_provider.dart';
import 'package:flutter_muxpod/screens/settings/settings_category.dart';
import 'package:flutter_muxpod/screens/settings/settings_row_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    // settingsProvider.build()/_loadSettings() の SystemChrome 呼び出しを no-op 化
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    container = ProviderContainer();
    // build() をトリガー（デフォルト language = 'system'）。
    // _loadSettings は fire-and-forget のため、非同期完了を待ってから検証する
    // （TEST-SETTINGS-PROVIDER-001 と同じ不安定要因 R-1 の回避）。
    container.read(settingsProvider);
    await pumpEventQueue();
  });

  tearDown(() {
    container.dispose();
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    // l10n 言語キャッシュが他テストへ波及しないようリセットする。
    setCachedLanguage(null);
  });

  Future<void> setLanguage(String language) async {
    await container.read(settingsProvider.notifier).setLanguage(language);
  }

  Future<void> setQuery(String query) async {
    container.read(settingsSearchProvider.notifier).setQuery(query);
  }

  /// フィルタ結果のヒット project を文字列化する（title=item.id）。
  List<String> hitIds() =>
      container.read(filteredSettingsProvider).map((h) => h.item.id).toList();

  group('settingsSearchProvider 基本', () {
    test('空クエリは空リストを返す', () {
      expect(container.read(settingsSearchProvider), '');
      expect(container.read(filteredSettingsProvider), isEmpty);
    });

    test('空白のみのクエリも空リスト（一覧表示を維持）', () async {
      await setQuery('   ');
      expect(container.read(filteredSettingsProvider), isEmpty);
    });

    test('setQuery / clear でクエリが保持される（非 autoDispose）', () async {
      await setQuery('font');
      expect(container.read(settingsSearchProvider), 'font');
      container.read(settingsSearchProvider.notifier).clear();
      expect(container.read(settingsSearchProvider), '');
      expect(container.read(filteredSettingsProvider), isEmpty);
    });
  });

  group('settingsSearchIndexProvider（language のみ watch・M-5）', () {
    test('言語切替で再構築される', () async {
      var rebuilds = 0;
      container.listen(
        settingsSearchIndexProvider,
        (_, _) => rebuilds++,
        fireImmediately: true,
      );
      expect(rebuilds, 1); // 初期値通知
      await setLanguage('ja');
      await pumpEventQueue();
      expect(rebuilds, 2);
      await setLanguage('en');
      await pumpEventQueue();
      expect(rebuilds, 3);
    });

    test('トグル変更（darkMode 等）では再構築されない', () async {
      var rebuilds = 0;
      container.listen(
        settingsSearchIndexProvider,
        (_, _) => rebuilds++,
        fireImmediately: true,
      );
      expect(rebuilds, 1); // 初期値通知のみ
      await container.read(settingsProvider.notifier).setDarkMode(false);
      await pumpEventQueue();
      await container.read(settingsProvider.notifier).setShowKeyOverlay(false);
      await pumpEventQueue();
      expect(rebuilds, 1);
    });

    test('インデックスは言語値を cross しても常に en/ja 両ロケールを並置する（M-2）', () async {
      // 'system'（端末ロケール=テスト en）でも両ロケール解決
      final systemIndex = container.read(settingsSearchIndexProvider);
      expect(
        systemIndex.items.length,
        45,
      ); // Display13+Behavior12+Connection17+About3
      expect(systemIndex.current, isNotNull);
      expect(systemIndex.other, isNotNull);

      await setLanguage('ja');
      final jaIndex = container.read(settingsSearchIndexProvider);
      expect(jaIndex.items.length, 45);
      expect(jaIndex.other, isNotNull); // en 側も並置

      await setLanguage('en');
      final enIndex = container.read(settingsSearchIndexProvider);
      expect(enIndex.items.length, 45);
      expect(enIndex.other, isNotNull); // ja 側も並置
    });
  });

  group('文言マッチ（大小文字・title/desc/カテゴリ/値ラベル）', () {
    test('大小文字 contains: "FONT" で font 系がヒット', () async {
      await setQuery('FONT');
      final ids = hitIds();
      expect(ids, contains('fontSize'));
      expect(ids, contains('fontFamily'));
      expect(ids, contains('minFontSize'));
    });

    test('title マッチ: "no results に近い" 以外の通常タイトル', () async {
      await setQuery('adjust');
      expect(hitIds(), contains('adjustMode'));
    });

    test('タイトル: "caret" で experimentalHerdrCaretPosition がヒット', () async {
      await setQuery('caret');
      expect(hitIds(), contains('experimentalHerdrCaretPosition'));
    });

    test('タイトル: "hyperlink" で experimentalHerdrHyperlinks がヒット', () async {
      await setQuery('hyperlink');
      expect(hitIds(), contains('experimentalHerdrHyperlinks'));
    });

    test('カテゴリ名マッチ: "Behavior" で Behavior カテゴリ全項目がヒット', () async {
      await setQuery('behavior');
      final ids = hitIds();
      expect(ids.length, 12); // Behavior は3グループ+フラット1の12項目（cjkMode は iOS のみ）
      expect(ids, contains('customButtons'));
      expect(ids, contains('invertPaneNavigation'));
    });

    test('値ラベル: "amoled" で theme がヒット', () async {
      await setQuery('amoled');
      expect(hitIds(), contains('theme'));
    });

    test('値ラベル: "auto fit" で adjustMode がヒット', () async {
      await setQuery('auto fit');
      expect(hitIds(), contains('adjustMode'));
    });

    test('値ラベル: "120" で maxRefreshRate がヒット', () async {
      await setQuery('120');
      expect(hitIds(), contains('maxRefreshRate'));
    });

    test('値ラベル: "dimming" で theme がヒット', () async {
      await setQuery('dimming');
      expect(hitIds(), contains('theme'));
    });

    test('値ラベル: "keepalive" で keepAliveTimeout がヒット', () async {
      await setQuery('keepalive');
      expect(hitIds(), contains('keepAliveTimeout'));
    });

    test('値ラベル: "jpeg" で imageOutputFormat がヒット', () async {
      await setQuery('jpeg');
      expect(hitIds(), contains('imageOutputFormat'));
    });

    test(
      '値ラベル: "above keyboard" で overlayPosition がヒット（ゲート項目・DR-10）',
      () async {
        await setQuery('above keyboard');
        expect(hitIds(), contains('overlayPosition'));
      },
    );

    test('ゲート項目（Overlay Position）は showKeyOverlay=false でもヒット対象', () async {
      await container.read(settingsProvider.notifier).setShowKeyOverlay(false);
      await setQuery('overlay');
      expect(hitIds(), contains('overlayPosition'));
      expect(hitIds(), contains('keyOverlay'));
    });
  });

  group('言語横断（en/ja 両ラベル照合・🤝A2）', () {
    test('ja 表示中に "font" がヒット（en ラベル照合）', () async {
      await setLanguage('ja');
      await setQuery('font');
      expect(hitIds(), contains('fontSize'));
    });

    test('en 表示中に「フォント」がヒット（ja ラベル照合）', () async {
      await setLanguage('en');
      await setQuery('フォント');
      expect(hitIds(), contains('fontSize'));
      expect(hitIds(), contains('fontFamily'));
    });

    test('"ssh" で clearHostKeys がヒット（ja 表示中でも）', () async {
      await setLanguage('ja');
      await setQuery('ssh');
      expect(hitIds(), contains('clearHostKeys'));
    });

    test(
      'ja 表示中に "caret" で experimentalHerdrCaretPosition がヒット（en ラベル照合）',
      () async {
        await setLanguage('ja');
        await setQuery('caret');
        expect(hitIds(), contains('experimentalHerdrCaretPosition'));
      },
    );

    test(
      'en 表示中に「実験的」で experimentalHerdrCaretPosition がヒット（ja ラベル照合）',
      () async {
        await setLanguage('en');
        await setQuery('実験的');
        expect(hitIds(), contains('experimentalHerdrCaretPosition'));
      },
    );

    test(
      'ja 表示中に "hyperlink" で experimentalHerdrHyperlinks がヒット（en ラベル照合）',
      () async {
        await setLanguage('ja');
        await setQuery('hyperlink');
        expect(hitIds(), contains('experimentalHerdrHyperlinks'));
      },
    );

    test(
      'en 表示中に「ハイパーリンク」で experimentalHerdrHyperlinks がヒット（ja ラベル照合）',
      () async {
        await setLanguage('en');
        await setQuery('ハイパーリンク');
        expect(hitIds(), contains('experimentalHerdrHyperlinks'));
      },
    );

    test("'system'（端末ロケール=テスト en）でも en/ja 両方言語でヒット（M-2）", () async {
      // 初期値 'system' のまま
      await setQuery('font');
      expect(hitIds(), contains('fontSize')); // en
      await setQuery('フォント');
      expect(hitIds(), contains('fontSize')); // ja
    });
  });

  group('ランキング（現在ロケール優先・カテゴリ順・order）', () {
    test('en 表示: 現在ロケールヒットが先頭（フォント→ja のみヒットは後）', () async {
      await setLanguage('en');
      await setQuery('th');
      final hits = container.read(filteredSettingsProvider);
      // 'theme' は en タイトルで current ヒットするため、ja のみの item より前
      final themeIdx = hits.indexWhere((h) => h.item.id == 'theme');
      if (themeIdx >= 0) {
        expect(
          hits.take(themeIdx + 1).every((h) => h.matchedInCurrentLocale),
          isTrue,
        );
      }
    });

    test('同一クエリでマッチが空でないときカテゴリ順 → order 順で並ぶ', () async {
      await setQuery('font');
      final hits = container.read(filteredSettingsProvider);
      final ordering = hits.map((h) => h.item.category.index).toList();
      // 非降順（カテゴリ順・同カテゴリ内は order 昇順）
      for (var i = 1; i < ordering.length; i++) {
        expect(
          ordering[i] >= ordering[i - 1],
          isTrue,
          reason: 'カテゴリ順に並ぶべき（${hits[i - 1].item.id} → ${hits[i].item.id}）',
        );
      }
      // 同カテゴリ内 order 昇順
      for (final group in hits.groupBy((h) => h.item.category)) {
        final orders = group.map((h) => h.item.orderInCategory).toList();
        expect(orders, List.of(orders)..sort(), reason: 'カテゴリ内 order 昇順');
      }
    });
  });

  group('experimentalHerdrHyperlinks の文言（副作用2点の明記）', () {
    // 確定した文言と一字一句一致することを確認する。
    // 副作用2点: (1) PC側のHerdrの表示が動く、(2) 17/20で別クライアントが切断され得る。
    const enTitle = 'Experimental: Herdr hyperlinks';
    const enDescription =
        'Experimental. Herdr connections only, best-effort (falls back to '
        'plain text without links on failure). Installs a small helper '
        'client on the SSH host. In scroll mode, the Herdr display on the '
        'PC scrolls briefly while links are fetched. With Herdr '
        'v0.7.5/v0.8.2, another client directly attached to the same pane '
        'may be disconnected.';
    const jaTitle = '実験的: Herdrハイパーリンク';
    const jaDescription =
        '実験的機能。Herdr接続のみで動作し、best-effortで取得します'
        '（失敗時はリンクなしの従来表示）。SSH先へ小さな補助クライアントを'
        '配置します。スクロールモードでは、リンク取得のためPC側のHerdrの'
        '表示が一時的にスクロールします。Herdr v0.7.5/v0.8.2では、'
        '同じペインに直接attachしている別のクライアントが切断されることが'
        'あります。';

    test('en の title/description が確定文言と一字一句一致する', () {
      final l10n = l10nForLanguage('en');
      expect(l10n.settingsExperimentalHerdrHyperlinksTitle, enTitle);
      expect(
        l10n.settingsExperimentalHerdrHyperlinksDescription,
        enDescription,
      );
      // 副作用2点が説明文に含まれる
      expect(enDescription, contains('the Herdr display on the PC scrolls'));
      expect(
        enDescription,
        contains('another client directly attached to the same pane'),
      );
    });

    test('ja の title/description が確定文言と一字一句一致する', () {
      final l10n = l10nForLanguage('ja');
      expect(l10n.settingsExperimentalHerdrHyperlinksTitle, jaTitle);
      expect(
        l10n.settingsExperimentalHerdrHyperlinksDescription,
        jaDescription,
      );
      // 副作用2点が説明文に含まれる
      expect(jaDescription, contains('PC側のHerdrの表示が一時的にスクロール'));
      expect(jaDescription, contains('別のクライアントが切断されることが'));
    });
  });

  group('CJK Mode のプラットフォーム対応', () {
    test('Android ではインデックスに cjkMode を含めない', () {
      final index = container.read(settingsSearchIndexProvider);
      expect(index.items.map((e) => e.id), isNot(contains('cjkMode')));
      expect(index.items.length, 45);
    });

    test('iOS ではインデックスに cjkMode を含める', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final index = container.read(settingsSearchIndexProvider);
      expect(index.items.map((e) => e.id), contains('cjkMode'));
      expect(index.items.length, 46);
    });

    test('Android では "cjk" 検索で cjkMode がヒットしない', () async {
      await setQuery('cjk');
      expect(hitIds(), isNot(contains('cjkMode')));
    });

    test('iOS では "cjk" 検索で cjkMode がヒットする', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await setQuery('cjk');
      expect(hitIds(), contains('cjkMode'));
    });
  });

  group('隠れた従属行のリビール先（settingsRevealRowId）', () {
    test(
      'JPEG quality / custom dimensions / overlay controls は操作行へフォールバック',
      () {
        expect(settingsRevealRowId('imageJpegQuality'), 'imageOutputFormat');
        expect(settingsRevealRowId('imageMaxWidth'), 'imageResize');
        expect(settingsRevealRowId('imageMaxHeight'), 'imageResize');
        for (final id in [
          'modifierKeys',
          'specialKeys',
          'arrowKeys',
          'shortcutKeys',
          'overlayPosition',
        ]) {
          expect(settingsRevealRowId(id), 'keyOverlay', reason: id);
        }
      },
    );

    test('常時表示の行は自身のまま', () {
      expect(settingsRevealRowId('imageOutputFormat'), 'imageOutputFormat');
      expect(settingsRevealRowId('imageResize'), 'imageResize');
      expect(settingsRevealRowId('keyOverlay'), 'keyOverlay');
      expect(settingsRevealRowId('clearHostKeys'), 'clearHostKeys');
    });
  });

  group('検索対象の完全性（全45項目・Android）', () {
    test('45項目すべてが descriptor に存在しカテゴリと order が一意', () {
      final index = container.read(settingsSearchIndexProvider);
      final ids = index.items.map((e) => e.id).toList();
      expect(ids.toSet().length, 45);
      expect(
        ids,
        containsAll([
          'openLinksDirectly',
          'experimentalHerdrHyperlinks',
          'keepAliveTimeout',
          'background-mobile',
          'background-wifi',
          'background-unknown',
        ]),
      );
      // カテゴリ内 order が一意（0..n-1 の重複なし）
      for (final category in SettingsCategory.values) {
        final perCategory =
            index.items.where((e) => e.category == category).toList()
              ..sort((a, b) => a.orderInCategory.compareTo(b.orderInCategory));
        final orders = perCategory.map((e) => e.orderInCategory).toList();
        expect(orders.toSet().length, orders.length);
        expect(orders, List.of(orders)..sort());
      }
      expect(
        index.items.where((e) => e.category == SettingsCategory.display).length,
        13,
      );
      expect(
        index.items
            .where((e) => e.category == SettingsCategory.behavior)
            .length,
        12,
      );
      expect(
        index.items
            .where((e) => e.category == SettingsCategory.connection)
            .length,
        17,
      );
      expect(
        index.items.where((e) => e.category == SettingsCategory.about).length,
        3,
      );
    });
  });
}

extension _GroupBy<T> on Iterable<T> {
  Iterable<List<T>> groupBy(SettingsCategory Function(T) keyOf) sync* {
    final groups = <SettingsCategory, List<T>>{};
    for (final e in this) {
      groups.putIfAbsent(keyOf(e), () => []).add(e);
    }
    yield* groups.values;
  }
}
