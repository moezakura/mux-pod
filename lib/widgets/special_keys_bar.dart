import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/custom_keys/custom_key_button.dart';
import '../theme/mux_tokens.dart';
import 'mux_key_row.dart';
import 'special_keys_bar_rows.dart';
import 'special_keys_bar_tool_buttons.dart';
import 'special_keys_direct_input_engine.dart';
import 'special_keys_modifier_state.dart';
import 'special_keys_row_scrollers.dart';
import 'special_keys_token_view.dart';
import 'special_keys_tmux_composer.dart';

class SpecialKeysBar extends StatefulWidget {
  final void Function(String key) onKeyPressed;
  final void Function(String tmuxKey) onSpecialKeyPressed;
  final VoidCallback? onInputTap;
  final bool hapticFeedback;
  final bool directInputEnabled;
  final VoidCallback? onDirectInputToggle;
  final bool cjkMode;
  final bool keepKeyboardOnEnter;
  final VoidCallback? onImagePickRequested;
  final List<CustomKeyButton> customButtons;
  final List<List<String>> rows;
  final void Function(CustomKeyButton)? onCustomButtonEdit;
  final VoidCallback? onManageButtons;
  final VoidCallback? onHistory;

  const SpecialKeysBar({
    super.key,
    required this.onKeyPressed,
    required this.onSpecialKeyPressed,
    required this.rows,
    this.onInputTap,
    this.hapticFeedback = true,
    this.directInputEnabled = false,
    this.onDirectInputToggle,
    this.cjkMode = false,
    this.keepKeyboardOnEnter = false,
    this.onImagePickRequested,
    this.customButtons = const [],
    this.onCustomButtonEdit,
    this.onManageButtons,
    this.onHistory,
  });

  @override
  State<SpecialKeysBar> createState() => _SpecialKeysBarState();
}

class _SpecialKeysBarState extends State<SpecialKeysBar> {
  final SpecialKeysModifierState _modifiers = SpecialKeysModifierState();
  late final SpecialKeysRowScrollers _scrollers;
  late final SpecialKeysDirectInputEngine _engine;
  final SpecialKeysTmuxComposer _composer = const SpecialKeysTmuxComposer();

  SpecialKeysBarCallbacks _callbacksFor(SpecialKeysBar w) =>
      SpecialKeysBarCallbacks(
        onKeyPressed: w.onKeyPressed,
        onSpecialKeyPressed: w.onSpecialKeyPressed,
        hapticFeedback: w.hapticFeedback,
      );

  @override
  void initState() {
    super.initState();
    _scrollers = SpecialKeysRowScrollers(isActive: () => mounted);
    _engine = SpecialKeysDirectInputEngine(
      modifiers: _modifiers,
      callbacks: _callbacksFor(widget),
      isActive: () => mounted,
    )..attach(directInputEnabled: widget.directInputEnabled);
    _engine
      ..setCjkMode(widget.cjkMode)
      ..setKeepKeyboardOnEnter(widget.keepKeyboardOnEnter);
    _scrollers.sync(widget.rows.length);
    _modifiers.addListener(_onModifiersChanged);
  }

  void _onModifiersChanged() => setState(() {});

  @override
  void didUpdateWidget(SpecialKeysBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _engine.setCallbacks(_callbacksFor(widget));
    _engine.setCjkMode(widget.cjkMode);
    _engine.setKeepKeyboardOnEnter(widget.keepKeyboardOnEnter);
    if (widget.directInputEnabled && !oldWidget.directInputEnabled) {
      _engine.resetToSentinel();
    } else if (!widget.directInputEnabled && oldWidget.directInputEnabled) {
      _engine.clearForDeactivation();
    }
    if (widget.cjkMode != oldWidget.cjkMode && widget.directInputEnabled) {
      _engine.resetToSentinel();
    }
    _scrollers.sync(widget.rows.length);
    final shared = widget.rows.length < oldWidget.rows.length
        ? widget.rows.length
        : oldWidget.rows.length;
    for (var row = 0; row < shared; row++) {
      if (widget.rows[row].length > oldWidget.rows[row].length) {
        _scrollers.scheduleScrollToNewToken(
          row,
          atStart: SpecialKeysRowScrollers.grewAtStart(
            oldWidget.rows[row],
            widget.rows[row],
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _modifiers.removeListener(_onModifiersChanged);
    _modifiers.dispose();
    _engine.dispose();
    _scrollers.dispose();
    super.dispose();
  }

  void _sendSpecialKey(String tmuxKey) {
    final consumed = _modifiers.consumeAll();
    widget.onSpecialKeyPressed(
      _composer.composeSpecial(
        tmuxKey,
        shift: consumed.contains('S'),
        ctrl: consumed.contains('C'),
        alt: consumed.contains('M'),
      ),
    );
  }

  void _sendLiteralKey(String key) {
    final consumed = _modifiers.consumeAll();
    final composed = _composer.composeLiteral(
      key,
      shift: consumed.contains('S'),
      ctrl: consumed.contains('C'),
      alt: consumed.contains('M'),
    );
    if (composed != null) {
      widget.onSpecialKeyPressed(composed);
      return;
    }
    widget.onKeyPressed(key);
  }

  void _sendChord(String tmuxKey) {
    _modifiers.consumeAll();
    widget.onSpecialKeyPressed(tmuxKey);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final rowsForLayout = [
      for (final row in widget.rows)
        if (widget.directInputEnabled &&
            listEquals(row, CustomKeyRows.standardRow2))
          [...row, ...CustomKeyRows.directInputExtras]
        else
          row,
    ];
    final layout = SpecialKeysBarLayout.compute(
      rowsForLayout,
      directInputEnabled: widget.directInputEnabled,
      hasImage: widget.onImagePickRequested != null,
    );
    final tokenView = SpecialKeysTokenView(
      modifiers: _modifiers,
      callbacks: _callbacksFor(widget),
      customButtons: widget.customButtons,
      directInputEnabled: widget.directInputEnabled,
      onInputTap: widget.onInputTap,
      onDirectInputToggle: widget.onDirectInputToggle,
      onImagePickRequested: widget.onImagePickRequested,
      onCustomButtonEdit: widget.onCustomButtonEdit,
      onHistory: widget.onHistory,
      sendSpecialKey: _sendSpecialKey,
      sendLiteralKey: _sendLiteralKey,
      sendChord: _sendChord,
    );

    final visibleRows = layout.visibleRows;
    final ctrlHostRow = visibleRows.indexWhere((row) => row.contains('ctrl'));

    return TextFieldTapRegion(
      child: Container(
        decoration: BoxDecoration(
          color: tokens.bg3,
          border: Border(top: BorderSide(color: tokens.l1, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var row = 0; row < visibleRows.length; row++)
                if (row == ctrlHostRow)
                  _buildChordHostRow(
                    context,
                    row,
                    visibleRows[row],
                    hostsPencil: row == layout.pencilHost,
                    tokenView: tokenView,
                  )
                else
                  _buildPlainRow(
                    context,
                    row,
                    visibleRows[row],
                    hostsPencil: row == layout.pencilHost,
                    tokenView: tokenView,
                  ),
              if (layout.pencilHost < 0)
                _buildPencilOnlyRow(context, tokenView: tokenView),
              if (widget.directInputEnabled) DirectInputRow(engine: _engine),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlainRow(
    BuildContext context,
    int row,
    List<String> tokens, {
    required bool hostsPencil,
    required SpecialKeysTokenView tokenView,
  }) {
    if (tokens.isEmpty && !hostsPencil) {
      return const SizedBox.shrink();
    }
    final children = <Widget>[
      for (final token in tokens) tokenView.build(context, token, height: 40),
    ];
    return MuxKeyRow(
      controller: _scrollers.controllerAt(row),
      height: MuxSizes.keyRow,
      trailing: hostsPencil
          ? ManageButton(onTap: widget.onManageButtons)
          : null,
      children: children,
    );
  }

  Widget _buildChordHostRow(
    BuildContext context,
    int row,
    List<String> tokens, {
    required bool hostsPencil,
    required SpecialKeysTokenView tokenView,
  }) {
    final ctrlIndex = tokens.indexOf('ctrl');
    final ctrl = _modifiers.ctrl;
    final chordTokens = <String>[
      for (var i = 0; i < SpecialKeysTokenView.ctrlChords.length; i++)
        '${SpecialKeysTokenView.chordPrefix}$i',
    ];
    final children = <Widget>[];

    final prefixRun = <String>[];
    void flushPrefixRun() {
      if (prefixRun.isEmpty) return;
      children.add(
        _fadeSegment(
          context,
          child: ctrl ? null : _capsRow(context, prefixRun, tokenView),
          active: ctrl,
        ),
      );
      prefixRun.clear();
    }

    for (var i = 0; i < ctrlIndex; i++) {
      final token = tokens[i];
      if (CustomKeyRows.isCustomToken(token)) {
        flushPrefixRun();
        children.add(tokenView.build(context, token, height: 40));
      } else {
        prefixRun.add(token);
      }
    }
    flushPrefixRun();

    children.add(tokenView.build(context, 'ctrl', height: 40));

    final suffixHasCustom = tokens
        .skip(ctrlIndex + 1)
        .any(CustomKeyRows.isCustomToken);
    var chordsEmitted = false;

    void addChordSegment() {
      if (chordsEmitted) return;
      chordsEmitted = true;
      children.add(
        _fadeSegment(
          context,
          child: _capsRow(context, chordTokens, tokenView),
          active: true,
        ),
      );
    }

    void flushSuffixRun(List<String> run, {required bool emitChords}) {
      if (run.isEmpty) return;
      if (!ctrl) {
        children.add(
          _fadeSegment(
            context,
            child: _capsRow(context, run, tokenView),
            active: false,
          ),
        );
        return;
      }
      final arrows = run
          .where(SpecialKeysTokenView.arrowTokens.contains)
          .toList(growable: false);
      final includeChords = emitChords && !chordsEmitted;
      if (includeChords) chordsEmitted = true;
      final activeTokens = <String>[
        if (includeChords) ...chordTokens,
        ...arrows,
      ];
      children.add(
        _fadeSegment(
          context,
          child: activeTokens.isEmpty
              ? null
              : _capsRow(context, activeTokens, tokenView),
          active: true,
        ),
      );
    }

    final suffixRun = <String>[];
    for (var i = ctrlIndex + 1; i < tokens.length; i++) {
      final token = tokens[i];
      if (CustomKeyRows.isCustomToken(token)) {
        flushSuffixRun(suffixRun, emitChords: !suffixHasCustom);
        suffixRun.clear();
        children.add(tokenView.build(context, token, height: 40));
      } else {
        suffixRun.add(token);
      }
    }
    flushSuffixRun(suffixRun, emitChords: !suffixHasCustom);
    if (ctrl && suffixHasCustom) addChordSegment();

    if (ctrl && !chordsEmitted) {
      children.add(_capsRow(context, chordTokens, tokenView));
    }

    return MuxKeyRow(
      controller: _scrollers.controllerAt(row),
      height: MuxSizes.keyRow,
      trailing: hostsPencil
          ? ManageButton(onTap: widget.onManageButtons)
          : null,
      children: children,
    );
  }

  Widget _fadeSegment(
    BuildContext context, {
    required Widget? child,
    required bool active,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 160),
      switchInCurve: MuxMotion.out,
      switchOutCurve: MuxMotion.out,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, if (current != null) current],
      ),
      child: child == null
          ? const SizedBox.shrink(key: ValueKey('empty'))
          : KeyedSubtree(
              key: ValueKey(active ? 'chords' : 'keys'),
              child: child,
            ),
    );
  }

  Widget _capsRow(
    BuildContext context,
    List<String> tokens,
    SpecialKeysTokenView tokenView,
  ) {
    final caps = <Widget>[];
    for (var i = 0; i < tokens.length; i++) {
      if (i > 0) caps.add(const SizedBox(width: MuxSpacing.gapSm));
      caps.add(tokenView.build(context, tokens[i], height: 40));
    }
    return Row(mainAxisSize: MainAxisSize.min, children: caps);
  }

  Widget _buildPencilOnlyRow(
    BuildContext context, {
    required SpecialKeysTokenView tokenView,
  }) {
    return MuxKeyRow(
      height: MuxSizes.keyRow,
      trailing: ManageButton(onTap: widget.onManageButtons),
      children: const [],
    );
  }
}
