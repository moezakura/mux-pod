import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/mux_tokens.dart';
import 'mux_button.dart';
import 'mux_glass.dart';
import 'mux_row.dart';
import 'mux_top_bar.dart';

enum MuxSheetDetent { medium, large }

class MuxSheetPage {
  const MuxSheetPage({
    required this.title,
    required this.builder,
    this.subtitle,
    this.foot,
  });

  final String title;
  final String? subtitle;
  final WidgetBuilder builder;
  final Widget? foot;
}

class MuxSheetController extends ChangeNotifier {
  MuxSheetController({MuxSheetDetent initialDetent = MuxSheetDetent.medium})
    : _detent = initialDetent;

  MuxSheetDetent _detent;
  bool _closed = false;
  final List<MuxSheetPage> _pages = [];
  void Function(Object? result)? _closeRoute;

  MuxSheetDetent get detent => _detent;

  bool get isClosed => _closed;

  bool get canPopPage => _pages.isNotEmpty;

  void setDetent(MuxSheetDetent detent) {
    if (_closed || _detent == detent) return;
    _detent = detent;
    notifyListeners();
  }

  void pushPage(MuxSheetPage page) {
    if (_closed) return;
    _pages.add(page);
    notifyListeners();
  }

  void popPage() {
    if (_closed || _pages.isEmpty) return;
    _pages.removeLast();
    notifyListeners();
  }

  void close([Object? result]) {
    if (_closed) return;
    _closed = true;
    notifyListeners();
    _closeRoute?.call(result);
  }
}

class _SheetBodyScope extends InheritedWidget {
  const _SheetBodyScope({required this.expandFirst, required super.child});

  final bool expandFirst;

  @override
  bool updateShouldNotify(_SheetBodyScope oldWidget) =>
      expandFirst != oldWidget.expandFirst;
}

class MuxSheet extends StatelessWidget {
  const MuxSheet({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.leadingIcon,
    this.actions = const [],
    this.cancelLabel,
    this.doneLabel,
    this.onCancel,
    this.onDone,
    this.foot,
    this.child,
    this.scrollable = true,
    this.showGrabber = true,
    this.padding = const EdgeInsets.symmetric(horizontal: MuxSpacing.cardIn),
  });

  final String? title;
  final String? subtitle;
  final Widget? leading;
  final IconData? leadingIcon;
  final List<Widget> actions;
  final String? cancelLabel;
  final String? doneLabel;
  final VoidCallback? onCancel;
  final VoidCallback? onDone;
  final Widget? foot;
  final Widget? child;
  final bool scrollable;
  final bool showGrabber;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final hasDialogActions =
        cancelLabel != null ||
        (doneLabel != null && leading == null && leadingIcon == null);
    const minPinnedSheetHeight = 300.0;
    final titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: hasDialogActions
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.textTitle,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.textMeta,
          ),
      ],
    );

    Widget? header;
    if (title != null) {
      if (hasDialogActions) {
        final scaler = MediaQuery.textScalerOf(context);
        final height =
            scaler.scale(tokens.textTitle.fontSize!) *
                tokens.textTitle.height! +
            (subtitle == null
                ? 0
                : scaler.scale(tokens.textMeta.fontSize!) *
                      tokens.textMeta.height!);
        header = SizedBox(
          height: math.max(MuxSizes.topBar, height + MuxSpacing.gapMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: MuxSpacing.cardIn),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxActionWidth =
                    constraints.maxWidth *
                    (cancelLabel != null && doneLabel != null ? 0.40 : 0.60);
                return NavigationToolbar(
                  middleSpacing: MuxSpacing.gapSm,
                  leading: cancelLabel == null
                      ? null
                      : _SheetTextAction(
                          label: cancelLabel!,
                          color: tokens.t2,
                          maxWidth: maxActionWidth,
                          onTap:
                              onCancel ??
                              () => Navigator.of(context).maybePop(),
                        ),
                  middle: titleBlock,
                  trailing: doneLabel == null
                      ? null
                      : _SheetTextAction(
                          label: doneLabel!,
                          color: tokens.accentInk,
                          weight: FontWeight.w600,
                          maxWidth: maxActionWidth,
                          onTap: onDone,
                        ),
                );
              },
            ),
          ),
        );
      } else {
        header = ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxActionWidth = constraints.maxWidth * 0.40;
                return Row(
                  children: [
                    if (leading != null)
                      leading!
                    else if (leadingIcon != null)
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: tokens.fill1,
                          shape: BoxShape.circle,
                          border: Border.all(color: tokens.l1, width: 1),
                        ),
                        child: Icon(leadingIcon, size: 20, color: tokens.t2),
                      ),
                    if (leading != null || leadingIcon != null)
                      const SizedBox(width: 10),
                    Expanded(child: titleBlock),
                    for (final action in actions) action,
                    if (doneLabel != null)
                      _SheetTextAction(
                        label: doneLabel!,
                        color: tokens.accentInk,
                        weight: FontWeight.w600,
                        maxWidth: maxActionWidth,
                        onTap: onDone,
                      ),
                  ],
                );
              },
            ),
          ),
        );
      }
    }

    final bodyPadding = child == null
        ? null
        : Padding(padding: padding, child: child);

    final footWidget = foot == null
        ? null
        : SafeArea(
            top: false,
            child: Padding(padding: const EdgeInsets.all(12), child: foot),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scrollWholeSheet =
            constraints.hasBoundedHeight &&
            constraints.maxHeight < minPinnedSheetHeight;
        Widget? body;
        if (bodyPadding != null) {
          if (scrollWholeSheet || !scrollable) {
            body = bodyPadding;
          } else {
            final scope = context
                .dependOnInheritedWidgetOfExactType<_SheetBodyScope>();
            body = Flexible(
              child: SingleChildScrollView(
                physics: scope == null
                    ? null
                    : scope.expandFirst
                    ? const NeverScrollableScrollPhysics()
                    : const ClampingScrollPhysics(),
                child: bodyPadding,
              ),
            );
          }
        }
        final column = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showGrabber)
              Semantics(
                label: MaterialLocalizations.of(context).bottomSheetLabel,
                child: Padding(
                  padding: const EdgeInsets.only(top: 7, bottom: 6),
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: tokens.t4,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            if (header != null)
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: tokens.l1, width: 0.5),
                  ),
                ),
                child: header,
              ),
            if (body != null) body,
            if (footWidget != null) footWidget,
          ],
        );
        if (!scrollWholeSheet) return column;
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: column,
        );
      },
    );
  }
}

class _SheetTextAction extends StatefulWidget {
  const _SheetTextAction({
    required this.label,
    required this.color,
    required this.onTap,
    this.weight = FontWeight.w400,
    this.maxWidth,
  });

  final String label;
  final Color color;
  final VoidCallback? onTap;
  final FontWeight weight;
  final double? maxWidth;

  @override
  State<_SheetTextAction> createState() => _SheetTextActionState();
}

class _SheetTextActionState extends State<_SheetTextAction> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final tappable = widget.onTap != null;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Center(
          widthFactor: 1,
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.textBody.copyWith(
              color: widget.color,
              fontWeight: widget.weight,
            ),
          ),
        ),
      ),
    );
    final action = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth ?? double.infinity),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: tappable ? (_) => _setPressed(true) : null,
        onTapUp: tappable ? (_) => _setPressed(false) : null,
        onTapCancel: tappable ? () => _setPressed(false) : null,
        onTap: widget.onTap,
        child: Opacity(opacity: _pressed ? 0.5 : 1, child: content),
      ),
    );
    if (!tappable) return action;
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: widget.label,
      onTap: widget.onTap,
      child: ExcludeSemantics(child: action),
    );
  }
}

Future<T?> showMuxSheet<T>(
  BuildContext context, {
  required Widget Function(BuildContext context, MuxSheetController controller)
  builder,
  MuxSheetDetent initialDetent = MuxSheetDetent.medium,
  bool dismissible = true,
  bool dragEnabled = true,
  bool useRootNavigator = true,
}) {
  final tokens = context.mux;
  final barrierLabel = MaterialLocalizations.of(
    context,
  ).modalBarrierDismissLabel;
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final route = _MuxSheetRoute<T>(
    builder: builder,
    initialDetent: initialDetent,
    dismissible: dismissible,
    dragEnabled: dragEnabled,
    barrierColorValue: tokens.sheetScrim,
    barrierLabelValue: barrierLabel,
  );
  return navigator.push<T>(route);
}

class _MuxSheetRoute<T> extends PopupRoute<T> {
  _MuxSheetRoute({
    required this.builder,
    required this.initialDetent,
    required this.dismissible,
    required this.dragEnabled,
    required this.barrierColorValue,
    required this.barrierLabelValue,
  });

  final Widget Function(BuildContext context, MuxSheetController controller)
  builder;
  final MuxSheetDetent initialDetent;
  final bool dismissible;
  final bool dragEnabled;
  final Color barrierColorValue;
  final String barrierLabelValue;

  @override
  bool get barrierDismissible => dismissible;

  @override
  Color? get barrierColor => barrierColorValue;

  @override
  String? get barrierLabel => barrierLabelValue;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration => MuxMotion.leaveSheet;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return Material(
      type: MaterialType.transparency,
      child: _MuxSheetHost(
        builder: builder,
        initialDetent: initialDetent,
        dismissible: dismissible,
        dragEnabled: dragEnabled,
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: MuxMotion.out,
      reverseCurve: MuxMotion.ease,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
  }
}

class _MuxSheetHost extends StatefulWidget {
  const _MuxSheetHost({
    required this.builder,
    required this.initialDetent,
    required this.dismissible,
    required this.dragEnabled,
  });

  final Widget Function(BuildContext context, MuxSheetController controller)
  builder;
  final MuxSheetDetent initialDetent;
  final bool dismissible;
  final bool dragEnabled;

  @override
  State<_MuxSheetHost> createState() => _MuxSheetHostState();
}

class _MuxSheetHostState extends State<_MuxSheetHost> {
  late final MuxSheetController _controller;
  late final FocusScopeNode _focusScopeNode;
  final GlobalKey _sheetKey = GlobalKey();
  bool _dragging = false;
  double _dragOffset = 0;
  double _largeHeight = 0;
  double _mediumHeight = 0;
  bool _hasLarge = false;
  bool _canExpand = false;
  bool _detentCrossed = false;
  double _startHeight = 0;
  final GlobalKey _contentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller = MuxSheetController(initialDetent: widget.initialDetent);
    _controller.addListener(_onControllerChanged);
    _focusScopeNode = FocusScopeNode(
      debugLabel: 'MuxSheet',
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller._closeRoute = (result) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      navigator.pop(result);
    };
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller._closed = true;
    _controller.removeListener(_onControllerChanged);
    _controller._closeRoute = null;
    _controller.dispose();
    _focusScopeNode.dispose();
    super.dispose();
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (_controller.canPopPage) {
        _controller.popPage();
      } else if (widget.dismissible) {
        Navigator.of(context).maybePop();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // Only the unconsumed part of a finger drag at the top belongs to the sheet.
  bool _onBodyScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical ||
        !widget.dragEnabled ||
        _controller.detent != MuxSheetDetent.large) {
      return false;
    }
    if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        notification.overscroll < 0) {
      if (!_dragging) _beginDrag();
      setState(() => _dragOffset -= notification.overscroll);
      return true;
    }
    if (_dragging && notification is ScrollEndNotification) {
      _onDragEnd(notification.dragDetails ?? DragEndDetails());
    } else if (_dragging &&
        notification is ScrollUpdateNotification &&
        notification.metrics.extentBefore > 0) {
      _onDragCancel();
    }
    return false;
  }

  void _beginDrag() {
    _startHeight = _sheetKey.currentContext!.size!.height;
    _canExpand = _hasLarge && _startHeight >= _mediumHeight - 0.5;
    _detentCrossed = false;
    setState(() => _dragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = _dragOffset + details.delta.dy;
    if (next < 0 && !_canExpand && _dragOffset == 0) return;
    if (_hasLarge && _canExpand) {
      final travel = _largeHeight - _mediumHeight;
      if (travel > 0) {
        final startedLarge = _controller.detent == MuxSheetDetent.large;
        final before = startedLarge
            ? _dragOffset >= travel
            : _dragOffset <= -travel;
        final after = startedLarge ? next >= travel : next <= -travel;
        if (before != after) {
          _detentCrossed = true;
          HapticFeedback.selectionClick();
        }
      }
    }
    setState(() => _dragOffset = _canExpand ? next : math.max(0, next));
  }

  void _onDragCancel() {
    if (!_dragging && _dragOffset == 0) return;
    setState(() {
      _dragging = false;
      _dragOffset = 0;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final offset = _dragOffset;
    final velocity = details.velocity.pixelsPerSecond.dy;
    final isLarge = _controller.detent == MuxSheetDetent.large && _hasLarge;
    final sheetHeight = _startHeight;
    final travel = _largeHeight - _mediumHeight;
    final belowMedium = offset - (isLarge ? travel : 0);
    setState(() {
      _dragging = false;
      _dragOffset = 0;
    });
    if (sheetHeight <= 0) return;

    if (widget.dismissible &&
        (belowMedium > math.min(sheetHeight, _mediumHeight) * 0.30 ||
            velocity > 1000)) {
      _controller.close();
      return;
    }
    if (isLarge) {
      if (offset > travel * 0.5 || velocity > 600) {
        if (!_detentCrossed) HapticFeedback.selectionClick();
        _controller.setDetent(MuxSheetDetent.medium);
      }
    } else if (_canExpand && _hasLarge) {
      if (offset < -math.min(travel * 0.5, sheetHeight * 0.25) ||
          velocity < -600) {
        if (!_detentCrossed) HapticFeedback.selectionClick();
        _controller.setDetent(MuxSheetDetent.large);
      }
    }
  }

  Widget _buildContent(BuildContext context) {
    final pages = _controller._pages;
    if (pages.isEmpty) {
      return widget.builder(context, _controller);
    }
    final page = pages.last;
    final parentLabel = pages.length > 1
        ? pages[pages.length - 2].title
        : MaterialLocalizations.of(context).backButtonTooltip;
    return MuxSheet(
      title: page.title,
      subtitle: page.subtitle,
      leading: MuxTopBarBackButton(
        label: parentLabel,
        onPressed: _controller.popPage,
      ),
      foot: page.foot,
      child: Builder(builder: page.builder),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final media = MediaQuery.of(context);
    final reduceMotion = media.disableAnimations;
    final bottomInset = media.viewInsets.bottom;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalHeight = constraints.maxHeight;
        final available = math.max(0.0, totalHeight - bottomInset);
        final topInset = media.padding.top;
        _largeHeight = math.max(
          0.0,
          available - topInset - media.padding.bottom - MuxSizes.topBar - 6,
        );
        _mediumHeight = math.max(300.0, available * 0.55);
        _hasLarge = _largeHeight - _mediumHeight >= 48;
        if (!_hasLarge) _mediumHeight = _largeHeight;

        final isLarge = _controller.detent == MuxSheetDetent.large && _hasLarge;
        final travel = _largeHeight - _mediumHeight;
        final displacement = (isLarge ? travel : 0.0) - _dragOffset;
        final expansion = _hasLarge
            ? (displacement / travel).clamp(0.0, 1.0)
            : 0.0;
        final translation = math.max(0.0, -displacement);
        final pages = _controller._pages;
        final content = AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          reverseDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          switchInCurve: MuxMotion.out,
          switchOutCurve: MuxMotion.ease,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topCenter,
            fit: StackFit.passthrough,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          transitionBuilder: (child, animation) {
            if (reduceMotion) return child;
            final slide =
                Tween<Offset>(
                  begin: const Offset(0.3, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: MuxMotion.out,
                    reverseCurve: MuxMotion.ease,
                  ),
                );
            return SlideTransition(
              position: slide,
              child: FadeTransition(opacity: animation, child: child),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(pages.isEmpty ? -1 : pages.length),
            child: _buildContent(context),
          ),
        );

        final sheetDuration = _dragging || reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 280);
        final sheet = TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: expansion, end: expansion),
          duration: sheetDuration,
          curve: MuxMotion.out,
          child: NotificationListener<ScrollNotification>(
            key: _contentKey,
            onNotification: _onBodyScroll,
            child: _SheetBodyScope(
              expandFirst: widget.dragEnabled && _hasLarge && !isLarge,
              child: content,
            ),
          ),
          builder: (context, animated, body) {
            final t = _dragging || reduceMotion ? expansion : animated;
            final inset = MuxSizes.sheetInset * (1 - t);
            final innerBottom = media.padding.bottom * t;
            final height = _mediumHeight + travel * t + innerBottom;
            final radius = BorderRadius.lerp(
              BorderRadius.circular(MuxRadii.sheetFloatR),
              const BorderRadius.vertical(
                top: Radius.circular(MuxRadii.sheetLargeR),
              ),
              t,
            )!;
            final floating = t < 0.999;
            final shadowAlpha = tokens.brightness == Brightness.dark
                ? 0.5
                : 0.18;
            return Padding(
              padding: EdgeInsets.only(
                left: inset,
                right: inset,
                bottom: inset + media.padding.bottom * (1 - t),
              ),
              child: ConstrainedBox(
                key: _sheetKey,
                constraints: BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: height * t,
                  maxHeight: height,
                ),
                child: MuxGlass(
                  borderRadius: radius,
                  border: floating
                      ? Border.all(
                          color: tokens.popEdge.withValues(
                            alpha: tokens.popEdge.a * (1 - t),
                          ),
                          width: 0.5,
                        )
                      : null,
                  boxShadow: floating
                      ? [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.shadow
                                .withValues(alpha: shadowAlpha * (1 - t)),
                            blurStyle: BlurStyle.outer,
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ]
                      : const <BoxShadow>[],
                  child: Padding(
                    padding: EdgeInsets.only(bottom: innerBottom),
                    child: body,
                  ),
                ),
              ),
            );
          },
        );

        final interactiveSheet = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragStart: widget.dragEnabled ? (_) => _beginDrag() : null,
          onVerticalDragUpdate: widget.dragEnabled ? _onDragUpdate : null,
          onVerticalDragEnd: widget.dragEnabled ? _onDragEnd : null,
          onVerticalDragCancel: widget.dragEnabled ? _onDragCancel : null,
          child: AnimatedContainer(
            duration: _dragging || reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: MuxMotion.out,
            transform: Matrix4.translationValues(0, translation, 0),
            child: sheet,
          ),
        );

        return PopScope(
          canPop: !_controller.canPopPage,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              _controller._closed = true;
            } else if (_controller.canPopPage) {
              _controller.popPage();
            }
          },
          child: FocusTraversalGroup(
            child: FocusScope(
              node: _focusScopeNode,
              autofocus: true,
              onKeyEvent: _onKeyEvent,
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                scopesRoute: true,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedPadding(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      curve: MuxMotion.out,
                      padding: EdgeInsets.only(bottom: bottomInset),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: MediaQuery.removePadding(
                          context: context,
                          removeBottom: true,
                          child: SafeArea(top: false, child: interactiveSheet),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<bool> showMuxConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
  IconData? icon,
}) async {
  final result = await showMuxSheet<bool>(
    context,
    builder: (sheetContext, controller) {
      final tokens = sheetContext.mux;
      return MuxSheet(
        title: title,
        leadingIcon: icon,
        showGrabber: false,
        foot: Row(
          children: [
            Expanded(
              child: MuxButton(
                label: cancelLabel,
                variant: MuxButtonVariant.quiet,
                expanded: true,
                onPressed: () => controller.close(false),
              ),
            ),
            const SizedBox(width: MuxSpacing.touchGap),
            Expanded(
              child: MuxButton(
                label: confirmLabel,
                variant: destructive
                    ? MuxButtonVariant.dangerFilled
                    : MuxButtonVariant.primary,
                expanded: true,
                minHeight: 50,
                onPressed: () => controller.close(true),
              ),
            ),
          ],
        ),
        child: message == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  message,
                  style: tokens.textSub.copyWith(color: tokens.t2),
                ),
              ),
      );
    },
  );
  return result ?? false;
}

class MuxChoice<T> {
  const MuxChoice({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
}

Future<T?> showMuxChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<MuxChoice<T>> choices,
  T? selected,
  String? cancelLabel,
}) {
  return showMuxSheet<T>(
    context,
    builder: (sheetContext, controller) {
      final tokens = sheetContext.mux;
      return MuxSheet(
        title: title,
        cancelLabel: cancelLabel,
        onCancel: () => controller.close(),
        scrollable: true,
        child: MuxSection(
          dividerIndent: choices.any((choice) => choice.icon != null) ? 62 : 28,
          children: [
            for (final choice in choices)
              MuxRow(
                leading: choice.icon == null
                    ? null
                    : Icon(choice.icon, size: 20),
                title: choice.label,
                subtitle: choice.subtitle,
                selected: choice.value == selected,
                trailing: choice.value == selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: tokens.accentInk,
                      )
                    : null,
                onTap: () => controller.close(choice.value),
              ),
          ],
        ),
      );
    },
  );
}
