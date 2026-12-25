import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/mux_tokens.dart';
import 'mux_button.dart';
import 'mux_glass.dart';
import 'mux_press.dart';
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
    final titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tokens.textTitle,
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

    final hasDialogActions = cancelLabel != null || doneLabel != null;
    Widget? header;
    if (title != null) {
      if (hasDialogActions) {
        header = SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (cancelLabel != null)
                  _SheetTextAction(
                    label: cancelLabel!,
                    color: tokens.t2,
                    onTap: onCancel ?? () => Navigator.of(context).maybePop(),
                  )
                else
                  const SizedBox(width: 44),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: titleBlock,
                    ),
                  ),
                ),
                if (doneLabel != null)
                  _SheetTextAction(
                    label: doneLabel!,
                    color: tokens.accentInk,
                    weight: FontWeight.w600,
                    onTap: onDone,
                  )
                else
                  const SizedBox(width: 44),
              ],
            ),
          ),
        );
      } else {
        header = ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Row(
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
              ],
            ),
          ),
        );
      }
    }

    Widget? body;
    if (child != null) {
      final padded = Padding(padding: padding, child: child);
      body = scrollable
          ? Flexible(child: SingleChildScrollView(child: padded))
          : padded;
    }

    final footWidget = foot == null
        ? null
        : SafeArea(
            top: false,
            child: Padding(padding: const EdgeInsets.all(12), child: foot),
          );

    return Column(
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
        if (header != null) header,
        if (body != null) body,
        if (footWidget != null) footWidget,
      ],
    );
  }
}

class _SheetTextAction extends StatelessWidget {
  const _SheetTextAction({
    required this.label,
    required this.color,
    required this.onTap,
    this.weight = FontWeight.w400,
  });

  final String label;
  final Color color;
  final VoidCallback? onTap;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return MuxPress(
      dip: true,
      borderRadius: MuxRadii.rCtl,
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tokens.textBody.copyWith(color: color, fontWeight: weight),
            ),
          ),
        ),
      ),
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

  void _onDragStart(DragStartDetails details) {
    if (!widget.dragEnabled) return;
    setState(() => _dragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.dragEnabled) return;
    var next = _dragOffset + details.delta.dy;
    if (_controller.detent == MuxSheetDetent.large && next < 0) {
      next *= 0.25;
    }
    setState(() => _dragOffset = next);
  }

  void _onDragCancel() {
    if (!_dragging && _dragOffset == 0) return;
    setState(() {
      _dragging = false;
      _dragOffset = 0;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (!widget.dragEnabled) {
      _onDragCancel();
      return;
    }
    final offset = _dragOffset;
    final velocity = details.velocity.pixelsPerSecond.dy;
    final render = _sheetKey.currentContext?.findRenderObject() as RenderBox?;
    final isLarge = _controller.detent == MuxSheetDetent.large && _hasLarge;
    final sheetHeight =
        render?.size.height ?? (isLarge ? _largeHeight : _mediumHeight);
    setState(() {
      _dragging = false;
      _dragOffset = 0;
    });
    if (sheetHeight <= 0) return;

    if (widget.dismissible &&
        (offset > sheetHeight * 0.30 || velocity > 1000)) {
      Navigator.of(context).pop();
      return;
    }
    if (isLarge) {
      if (offset > sheetHeight * 0.25 || velocity > 600) {
        HapticFeedback.selectionClick();
        _controller.setDetent(MuxSheetDetent.medium);
      }
    } else if (_hasLarge) {
      if (offset < -sheetHeight * 0.25 || velocity < -600) {
        HapticFeedback.selectionClick();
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
          available - topInset - MuxSizes.topBar - 6,
        );
        _mediumHeight = math.max(300.0, available * 0.55);
        if (_largeHeight - _mediumHeight < 48) {
          _mediumHeight = math.max(0.0, _largeHeight - 48);
        }
        _hasLarge = _largeHeight > 0 && _largeHeight - _mediumHeight >= 48;
        if (!_hasLarge && _largeHeight > 0) {
          _mediumHeight = _largeHeight;
        }

        final isLarge = _controller.detent == MuxSheetDetent.large && _hasLarge;
        final targetGlass = isLarge ? 1.0 : 0.0;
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
            fit: isLarge ? StackFit.expand : StackFit.loose,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          transitionBuilder: (child, animation) {
            if (reduceMotion) return child;
            final slide = Tween<Offset>(
              begin: const Offset(0.3, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: MuxMotion.out));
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
        final sheet = AnimatedContainer(
          key: _sheetKey,
          width: double.infinity,
          constraints: isLarge
              ? BoxConstraints.tightFor(height: _largeHeight)
              : BoxConstraints(maxHeight: _mediumHeight),
          duration: sheetDuration,
          curve: MuxMotion.out,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: targetGlass),
            duration: sheetDuration,
            curve: MuxMotion.out,
            builder: (context, t, _) {
              final radius = BorderRadius.lerp(
                BorderRadius.circular(MuxRadii.sheetFloatR),
                const BorderRadius.vertical(
                  top: Radius.circular(MuxRadii.sheetLargeR),
                ),
                t,
              )!;
              final glassActive = t < 0.999;
              final fill = Color.lerp(tokens.glassFill, tokens.bg6, t)!;
              final shadowAlpha = tokens.brightness == Brightness.dark
                  ? 0.5
                  : 0.18;
              return MuxGlass(
                borderRadius: radius,
                tint: fill,
                blurSigma: tokens.glassBlurSigma * (1 - t),
                border: glassActive
                    ? Border.all(
                        color: tokens.popEdge.withValues(
                          alpha: tokens.popEdge.a * (1 - t),
                        ),
                        width: 0.5,
                      )
                    : null,
                boxShadow: glassActive
                    ? [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.shadow
                              .withValues(alpha: shadowAlpha * (1 - t)),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : const <BoxShadow>[],
                glass: glassActive,
                child: content,
              );
            },
          ),
        );

        final interactiveSheet = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragStart: _onDragStart,
          onVerticalDragUpdate: _onDragUpdate,
          onVerticalDragEnd: _onDragEnd,
          onVerticalDragCancel: _onDragCancel,
          child: AnimatedContainer(
            duration: _dragging || reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: MuxMotion.out,
            transform: Matrix4.translationValues(0, _dragOffset, 0),
            child: sheet,
          ),
        );

        return PopScope(
          canPop: !_controller.canPopPage,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && _controller.canPopPage) {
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
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: isLarge ? 0 : MuxSizes.sheetInset,
                            right: isLarge ? 0 : MuxSizes.sheetInset,
                            bottom: isLarge ? 0 : MuxSizes.sheetInset,
                          ),
                          child: interactiveSheet,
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
        scrollable: false,
        foot: Row(
          children: [
            Expanded(
              child: MuxButton(
                label: cancelLabel,
                variant: MuxButtonVariant.quiet,
                onPressed: () => controller.close(false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MuxButton(
                label: confirmLabel,
                variant: destructive
                    ? MuxButtonVariant.danger
                    : MuxButtonVariant.primary,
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
          showDivider: true,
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
