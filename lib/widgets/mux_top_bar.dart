import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';
import 'mux_press.dart';

class MuxTopBar extends StatelessWidget implements PreferredSizeWidget {
  const MuxTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.countBadge,
    this.onTitleTap,
    this.bottom,
    this.backgroundColor,
    this.showBorder = true,
    this.forceSlim = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final String? countBadge;
  final VoidCallback? onTitleTap;
  final PreferredSizeWidget? bottom;
  final Color? backgroundColor;
  final bool showBorder;
  final bool forceSlim;

  @override
  Size get preferredSize =>
      Size.fromHeight(MuxSizes.topBar + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final topInset = MediaQuery.paddingOf(context).top;
    final slim =
        forceSlim ||
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.sizeOf(context).height < 520;
    final barHeight = slim ? MuxSizes.topBarSlim : MuxSizes.topBar;
    final root = leading == null && onTitleTap == null && !slim;
    final scaler = MediaQuery.textScalerOf(context);
    final titleStyle =
        root && scaler.scale(tokens.textPageTitle.fontSize!) <= barHeight * 0.66
        ? tokens.textPageTitle
        : tokens.textTitle;
    final showSubtitle =
        subtitle != null &&
        !slim &&
        scaler.scale(titleStyle.fontSize!) * titleStyle.height! +
                scaler.scale(tokens.textMeta.fontSize!) *
                    tokens.textMeta.height! <=
            barHeight;

    Widget titleBlock = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44, minWidth: 120),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: root ? MuxSpacing.pagePad : 8,
          end: 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                ),
                if (countBadge != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.fill2,
                        borderRadius: BorderRadius.circular(MuxRadii.rChip),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: MuxSpacing.gapSm,
                        ),
                        child: Text(
                          countBadge!,
                          maxLines: 1,
                          style: tokens.textMeta.copyWith(
                            color: tokens.t2,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (onTitleTap != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 11,
                      color: tokens.t3,
                    ),
                  ),
              ],
            ),
            if (showSubtitle)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tokens.textMeta,
              ),
          ],
        ),
      ),
    );

    if (onTitleTap != null) {
      titleBlock = MuxPress(
        borderRadius: MuxRadii.rCard,
        onTap: onTitleTap,
        child: titleBlock,
      );
    }

    final visibleActions = slim ? const <Widget>[] : actions;

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) leading!,
        Expanded(child: Semantics(header: true, child: titleBlock)),
        for (final action in visibleActions)
          SizedBox.square(
            dimension: MuxSizes.ctlH,
            child: root && action == visibleActions.last
                ? ClipOval(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.fill2,
                      ),
                      child: action,
                    ),
                  )
                : action,
          ),
        if (root && visibleActions.isNotEmpty)
          const SizedBox(width: MuxSpacing.gapSm),
      ],
    );

    return Container(
      decoration: BoxDecoration(color: backgroundColor ?? tokens.bg3),
      foregroundDecoration: showBorder && bottom == null
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: tokens.l1, width: 1)),
            )
          : null,
      padding: EdgeInsets.only(top: topInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: barHeight, child: row),
          if (bottom != null)
            SizedBox(
              height: bottom!.preferredSize.height,
              width: double.infinity,
              child: bottom!,
            ),
        ],
      ),
    );
  }
}

class MuxTopBarBackButton extends StatelessWidget {
  const MuxTopBarBackButton({super.key, this.label, this.onPressed});

  final String? label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final tooltip = MaterialLocalizations.of(context).backButtonTooltip;
    final ink = tokens.accentInk;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.30;
    final scaler = MediaQuery.textScalerOf(context);
    final lineHeight =
        scaler.scale(tokens.textBody.fontSize!) * tokens.textBody.height!;
    final maxLines = lineHeight * 2 <= MuxSizes.topBarSlim ? 2 : 1;
    final enlargedLabel =
        label != null &&
        scaler.scale(tokens.textBody.fontSize!) > tokens.textBody.fontSize!;

    final action = onPressed ?? () => Navigator.maybePop(context);
    return Semantics(
      container: true,
      button: true,
      label: tooltip,
      onTap: action,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: ExcludeSemantics(
          child: MuxPress(
            dip: true,
            borderRadius: MuxRadii.rCtl,
            semanticLabel: tooltip,
            onTap: action,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
                minWidth: MuxSizes.ctlH,
                minHeight: MuxSizes.ctlH,
              ),
              child: Padding(
                padding: enlargedLabel
                    ? const EdgeInsetsDirectional.only(
                        start: MuxSpacing.gapXs,
                        end: MuxSpacing.gapSm,
                      )
                    : const EdgeInsets.symmetric(horizontal: MuxSpacing.gapSm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.chevron_left, size: 22, color: ink),
                    if (label != null)
                      Flexible(
                        child: Text(
                          label!,
                          maxLines: maxLines,
                          overflow: maxLines == 2
                              ? TextOverflow.clip
                              : TextOverflow.ellipsis,
                          style: tokens.textBody.copyWith(color: ink),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
