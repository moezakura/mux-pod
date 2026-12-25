import 'package:flutter/material.dart';

import 'app_text_theme.dart';
import 'mux_tokens.dart';

/// アプリテーマ定義（Tern "Geist Glass" トークン準拠）の公開ファサード。
///
/// 色・型・間隔は [MuxTokens] とその補助定数から供給され、ビルダーは明暗で
/// 1 系統のみ。分岐はトークン差だけに閉じている。
class AppTheme {
  AppTheme._();

  /// ダークテーマ
  static ThemeData get dark => _build(MuxTokens.dark);

  /// 純黒 AMOLED ダークテーマ
  static ThemeData get amoled => _build(MuxTokens.amoled);

  /// ライトテーマ
  static ThemeData get light => _build(MuxTokens.light);

  /// JetBrains Mono モノスペースフォント
  static TextStyle get monoTextStyle => AppTextTheme.mono;

  static ThemeData _build(MuxTokens t) {
    final isLight = t.brightness == Brightness.light;
    final colorScheme = ColorScheme(
      brightness: t.brightness,
      primary: t.accent,
      onPrimary: Colors.white,
      primaryContainer: t.accentTint,
      onPrimaryContainer: t.accentInk,
      secondary: t.accent,
      onSecondary: Colors.white,
      secondaryContainer: t.accentTint,
      onSecondaryContainer: t.accentInk,
      tertiary: t.live,
      onTertiary: Colors.white,
      tertiaryContainer: t.liveTint,
      onTertiaryContainer: t.liveInk,
      error: t.bad,
      onError: Colors.white,
      errorContainer: t.badTint,
      onErrorContainer: t.badInk,
      surface: t.bg3,
      onSurface: t.t1,
      onSurfaceVariant: t.t2,
      surfaceContainerLowest: t.bg1,
      surfaceContainerLow: t.bg2,
      surfaceContainer: t.bg3,
      surfaceContainerHigh: t.bg4,
      surfaceContainerHighest: t.bg5,
      outline: t.l2,
      outlineVariant: t.l1,
      shadow: Colors.black,
      scrim: t.modalDim,
      surfaceTint: Colors.transparent,
    );

    final textTheme = AppTextTheme.geist(
      t,
    ).apply(bodyColor: t.t1, displayColor: t.t1);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MuxRadii.rCtl),
    );
    final controlSize = Size(0, MuxSizes.ctlH);
    final controlText = t.textSub.copyWith(
      fontWeight: FontWeight.w600,
      fontVariations: const [FontVariation('wght', 550)],
    );

    return ThemeData(
      useMaterial3: true,
      brightness: t.brightness,
      colorScheme: colorScheme,
      extensions: [t],
      scaffoldBackgroundColor: t.bg2,
      canvasColor: t.bg2,
      dividerColor: t.l1,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: t.fill1,
      focusColor: t.accentRing,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      iconTheme: IconThemeData(color: t.t2),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: t.bg3,
        foregroundColor: t.t1,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: MuxSizes.topBar,
        titleTextStyle: t.textTitle,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: t.bg4,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCard),
          side: BorderSide(color: t.l1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.bg1,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          borderSide: BorderSide(color: t.l1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          borderSide: BorderSide(color: t.l1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          borderSide: BorderSide(color: t.accentRing),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          borderSide: BorderSide(color: t.bad),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          borderSide: BorderSide(color: t.bad),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          borderSide: BorderSide(color: t.l1),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: MuxSpacing.cardIn,
          vertical: MuxSpacing.cardIn,
        ),
        labelStyle: t.textMeta.copyWith(color: t.t3),
        floatingLabelStyle: t.textMeta.copyWith(color: t.accentInk),
        hintStyle: t.textSub.copyWith(color: t.t4),
        helperStyle: t.textCap.copyWith(color: t.t3),
        errorStyle: t.textCap.copyWith(color: t.badInk),
        prefixIconColor: t.t3,
        suffixIconColor: t.t3,
      ),
      listTileTheme: ListTileThemeData(
        textColor: t.t1,
        iconColor: t.t2,
        tileColor: Colors.transparent,
        selectedColor: t.accentInk,
        selectedTileColor: t.selBg,
        minTileHeight: MuxSizes.row,
        contentPadding: EdgeInsets.symmetric(horizontal: MuxSpacing.pagePad),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: t.bg2,
        selectedItemColor: t.accentInk,
        unselectedItemColor: t.t3,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: t.textCap.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: t.textCap,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.bg2,
        elevation: 0,
        height: MuxSizes.bottomNav,
        indicatorColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return t.textCap.copyWith(
            color: selected ? t.accentInk : t.t3,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? t.accentInk : t.t3);
        }),
      ),
      dividerTheme: DividerThemeData(color: t.l1, thickness: 1, space: 1),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.accentInk,
          elevation: 0,
          minimumSize: controlSize,
          shape: buttonShape,
          textStyle: controlText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.accentFill,
          foregroundColor: Colors.white,
          disabledBackgroundColor: t.fill2,
          disabledForegroundColor: t.t4,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          minimumSize: controlSize,
          shape: buttonShape,
          textStyle: controlText,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.accentFill,
          foregroundColor: Colors.white,
          disabledBackgroundColor: t.fill2,
          disabledForegroundColor: t.t4,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          minimumSize: controlSize,
          shape: buttonShape,
          textStyle: controlText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.t1,
          backgroundColor: Colors.transparent,
          disabledForegroundColor: t.t4,
          side: BorderSide(color: t.l2),
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: controlSize,
          shape: buttonShape,
          textStyle: controlText,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll<double>(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return t.selBg;
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return t.t1;
            }
            return t.t3;
          }),
          side: WidgetStateProperty.all(BorderSide(color: t.l2)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MuxRadii.rCtl),
            ),
          ),
          textStyle: WidgetStateProperty.all(t.textSub),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.bg6,
        contentTextStyle: t.textSub,
        actionTextColor: t.accentInk,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCard),
          side: BorderSide(color: t.popEdge),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.bg6,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        barrierColor: t.modalDim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rPanel),
          side: BorderSide(color: t.popEdge),
        ),
        titleTextStyle: t.textTitle,
        contentTextStyle: t.textBody,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.bg6,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCard),
          side: BorderSide(color: t.popEdge),
        ),
        textStyle: t.textSub,
        labelTextStyle: WidgetStateProperty.all(t.textSub),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.bg6,
        modalBackgroundColor: t.bg6,
        modalBarrierColor: t.modalDim,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(MuxRadii.sheetFloatR),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return t.bg3;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return t.accentFill;
          }
          return t.fill3;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.accentFill,
        foregroundColor: Colors.white,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rCard),
        ),
        extendedTextStyle: controlText,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.accent,
        linearTrackColor: t.accentTint,
        circularTrackColor: t.accentTint,
        refreshBackgroundColor: t.bg3,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return t.accentFill;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(color: isLight ? t.l4 : t.l3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuxRadii.rChip),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return t.accentFill;
          }
          return t.t3;
        }),
      ),
    );
  }
}
