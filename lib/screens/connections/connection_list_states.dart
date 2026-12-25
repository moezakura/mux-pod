import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';

/// 接続一覧の「検索0件」表示。
///
/// 元は `ConnectionsScreen._buildNoResultsState`（private）。
/// 検索クリアは呼出元（シェル）が [_onClearSearch] で提供する
/// （検索状態 provider はシェルが所有するため）。
Widget buildConnectionNoResultsState(
  BuildContext context, {
  required VoidCallback onClearSearch,
}) {
  final tokens = context.mux;
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: tokens.fill2,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.search_off, size: 28, color: tokens.t3),
          ),
          const SizedBox(height: MuxSpacing.gapLg),
          Text(
            context.l10n.connNoResults,
            textAlign: TextAlign.center,
            style: tokens.textTitle,
          ),
          const SizedBox(height: MuxSpacing.gapSm),
          Text(
            context.l10n.connNoResultsHint,
            textAlign: TextAlign.center,
            style: tokens.textMeta,
          ),
          const SizedBox(height: MuxSpacing.gapLg),
          MuxButton(
            label: context.l10n.connClearSearch,
            icon: Icons.clear,
            onPressed: onClearSearch,
          ),
        ],
      ),
    ),
  );
}

/// 接続一覧の「空」表示。
///
/// 元は `ConnectionsScreen._buildEmptyState`（private）。
Widget buildConnectionEmptyState(BuildContext context, {VoidCallback? onAdd}) {
  final tokens = context.mux;
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: tokens.fill2,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.dns_outlined, size: 28, color: tokens.t3),
          ),
          const SizedBox(height: MuxSpacing.gapLg),
          Text(
            context.l10n.connEmpty,
            textAlign: TextAlign.center,
            style: tokens.textTitle,
          ),
          const SizedBox(height: MuxSpacing.gapSm),
          Text(
            context.l10n.connEmptyHint,
            textAlign: TextAlign.center,
            style: tokens.textMeta,
          ),
          if (onAdd != null) ...[
            const SizedBox(height: MuxSpacing.gapLg),
            MuxButton(
              label: context.l10n.connAddTitle,
              icon: Icons.add,
              variant: MuxButtonVariant.primary,
              onPressed: onAdd,
            ),
          ],
        ],
      ),
    ),
  );
}
