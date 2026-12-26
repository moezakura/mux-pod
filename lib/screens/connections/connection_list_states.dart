import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';

Widget _connectionMessageLayout({required Widget child}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final minHeight = math.max(0.0, constraints.maxHeight - 48);
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Center(child: child),
        ),
      );
    },
  );
}

/// 接続一覧の読み込み中スケルトン。
Widget buildConnectionLoadingState(BuildContext context) {
  final tokens = context.mux;
  return Semantics(
    label: context.l10n.connLoading,
    liveRegion: true,
    child: ExcludeSemantics(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: 5,
        separatorBuilder: (context, index) =>
            Container(height: 1, color: tokens.l1),
        itemBuilder: (context, index) => const _ConnectionSkeletonRow(),
      ),
    ),
  );
}

class _ConnectionSkeletonRow extends StatelessWidget {
  const _ConnectionSkeletonRow();

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: tokens.fill2,
        borderRadius: BorderRadius.circular(MuxRadii.rChip),
      ),
    );
    return SizedBox(
      height: MuxSizes.rowLg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 8, 24, 8),
        child: Row(
          children: [
            bar(20, 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.5,
                    child: bar(double.infinity, 12),
                  ),
                  const SizedBox(height: MuxSpacing.gapSm),
                  FractionallySizedBox(
                    widthFactor: 0.3,
                    child: bar(double.infinity, 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: MuxSpacing.gapSm),
            bar(8, 8),
            const SizedBox(width: MuxSpacing.gapSm),
            bar(20, 20),
          ],
        ),
      ),
    );
  }
}

/// 接続一覧のエラー表示。
Widget buildConnectionErrorState(
  BuildContext context, {
  required String error,
  required VoidCallback onRetry,
}) {
  final tokens = context.mux;
  return _connectionMessageLayout(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.error_outline, size: 48, color: tokens.bad),
        const SizedBox(height: MuxSpacing.gapLg),
        Text(
          context.l10n.connLoadError,
          textAlign: TextAlign.center,
          style: tokens.textTitle,
        ),
        const SizedBox(height: MuxSpacing.gapSm),
        Text(error, textAlign: TextAlign.center, style: tokens.textMeta),
        const SizedBox(height: MuxSpacing.gapLg),
        MuxButton(
          label: context.l10n.connRetry,
          icon: Icons.refresh,
          variant: MuxButtonVariant.primary,
          onPressed: onRetry,
        ),
      ],
    ),
  );
}

/// 接続一覧の「検索0件」表示。
Widget buildConnectionNoResultsState(
  BuildContext context, {
  required VoidCallback onClearSearch,
}) {
  final tokens = context.mux;
  return _connectionMessageLayout(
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
  );
}

/// 接続一覧の「空」表示。
Widget buildConnectionEmptyState(BuildContext context, {VoidCallback? onAdd}) {
  final tokens = context.mux;
  return _connectionMessageLayout(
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
  );
}
