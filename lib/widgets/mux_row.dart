import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';
import 'mux_press.dart';

class MuxSection extends StatelessWidget {
  const MuxSection({
    super.key,
    this.title,
    required this.children,
    this.padding,
    this.showDivider = true,
    this.dividerIndent = 62,
  });

  final String? title;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final bool showDivider;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final items = <Widget>[];
    if (title != null) {
      items.add(
        Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.only(left: 16, top: 22, bottom: 8),
            child: Text(
              title!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tokens.textSection,
            ),
          ),
        ),
      );
    }
    for (var i = 0; i < children.length; i++) {
      if (i > 0 && showDivider) {
        items.add(
          Container(
            height: 1,
            margin: EdgeInsets.only(left: dividerIndent),
            color: tokens.l1,
          ),
        );
      }
      items.add(children[i]);
    }
    return Padding(
      padding: padding ?? EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    );
  }
}

class MuxRow extends StatelessWidget {
  const MuxRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.destructive = false,
    this.selected = false,
    this.enabled = true,
    this.showChevron = false,
    this.minHeight,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool destructive;
  final bool selected;
  final bool enabled;
  final bool showChevron;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final rawHeight =
        minHeight ?? (subtitle != null ? MuxSizes.rowLg : MuxSizes.row);
    final height = rawHeight < MuxSizes.ctlH ? MuxSizes.ctlH : rawHeight;
    final tappable = onTap != null || onLongPress != null;
    final label = subtitle == null || subtitle!.isEmpty
        ? title
        : '$title, $subtitle';

    final titleColor = !enabled
        ? tokens.t4
        : destructive
        ? tokens.badInk
        : tokens.t1;
    final leadingColor = !enabled
        ? tokens.t4
        : destructive
        ? tokens.bad
        : tokens.t2;
    final subtitleColor = !enabled
        ? tokens.t4
        : selected
        ? tokens.t2
        : tokens.t3;

    final trailingWidget =
        trailing ??
        (showChevron
            ? Icon(Icons.chevron_right, size: 16, color: tokens.t4)
            : null);

    final leadingWidget = leading == null
        ? null
        : IconTheme.merge(
            data: IconThemeData(color: leadingColor, size: 20),
            child: leading!,
          );

    final textColumn = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: tappable ? 1 : null,
          overflow: tappable ? TextOverflow.ellipsis : TextOverflow.clip,
          style: tokens.textBody.copyWith(
            color: titleColor,
            fontWeight: selected || subtitle != null
                ? FontWeight.w500
                : FontWeight.w400,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: MuxSpacing.gapXs),
            child: Text(
              subtitle!,
              maxLines: tappable ? 1 : null,
              overflow: tappable ? TextOverflow.ellipsis : TextOverflow.clip,
              style: tokens.textMeta.copyWith(color: subtitleColor),
            ),
          ),
      ],
    );

    if (!tappable) {
      final content = Padding(
        padding: const EdgeInsets.only(left: 28, right: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  label: label,
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        if (leadingWidget != null) ...[
                          leadingWidget,
                          const SizedBox(width: 14),
                        ],
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: MuxSpacing.gapSm,
                            ),
                            child: textColumn,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (trailingWidget != null) ...[
                const SizedBox(width: 14),
                trailingWidget,
              ],
            ],
          ),
        ),
      );
      return Semantics(
        container: true,
        enabled: enabled,
        selected: selected,
        child: selected
            ? ColoredBox(color: tokens.fill3, child: content)
            : content,
      );
    }

    Widget row = MuxPress(
      dip: false,
      haptic: true,
      borderRadius: 0,
      semanticLabel: label,
      onTap: enabled ? onTap : null,
      onLongPress: enabled ? onLongPress : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Padding(
          padding: const EdgeInsets.only(left: 28, right: 24),
          child: Row(
            children: [
              if (leadingWidget != null) ...[
                leadingWidget,
                const SizedBox(width: 14),
              ],
              Expanded(child: textColumn),
              if (trailingWidget != null) ...[
                const SizedBox(width: 14),
                trailingWidget,
              ],
            ],
          ),
        ),
      ),
    );

    if (selected) {
      row = ColoredBox(color: tokens.fill3, child: row);
    }

    return Semantics(
      container: true,
      button: enabled,
      enabled: enabled,
      selected: selected,
      label: label,
      onTap: enabled ? onTap : null,
      onLongPress: enabled ? onLongPress : null,
      child: ExcludeSemantics(child: row),
    );
  }
}
