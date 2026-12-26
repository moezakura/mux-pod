import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/markdown_preview_provider.dart';
import '../../../utils/external_links.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../widgets/sftp_markdown_image.dart';
import 'markdown_code_block.dart';
import 'markdown_scroll_keys.dart';

class MarkdownPreviewBody extends StatelessWidget {
  const MarkdownPreviewBody({
    super.key,
    required this.state,
    required this.rawController,
    required this.renderedController,
    required this.showRendered,
    required this.mdBaseDirectory,
    required this.onReload,
  });

  final MarkdownPreviewState state;
  final ScrollController rawController;
  final ScrollController renderedController;
  final bool showRendered;
  final String mdBaseDirectory;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.mux;
    final l10n = context.l10n;

    if (state.isLoading) {
      return Center(
        child: Semantics(
          label: l10n.fileLoading,
          child: ExcludeSemantics(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.t3,
              ),
            ),
          ),
        ),
      );
    }

    if (state.error != null) {
      return _StateMessage(
        children: [
          Icon(Icons.warning_amber_rounded, size: 48, color: tokens.bad),
          const SizedBox(height: 16),
          Text(
            state.error!,
            textAlign: TextAlign.center,
            style: tokens.textSub.copyWith(color: tokens.t1),
          ),
          const SizedBox(height: 24),
          MuxButton(
            label: l10n.mdRetry,
            icon: Icons.refresh,
            variant: MuxButtonVariant.primary,
            onPressed: onReload,
          ),
        ],
      );
    }

    if (state.isTooLarge) {
      return _StateMessage(
        children: [
          Icon(Icons.error_outline, size: 48, color: tokens.warn),
          const SizedBox(height: 16),
          Text(
            l10n.mdFileTooLargeTitle,
            textAlign: TextAlign.center,
            style: tokens.textTitle,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.mdFileTooLargeMessage(state.size ?? 0),
            textAlign: TextAlign.center,
            style: tokens.textMeta.copyWith(color: tokens.t3),
          ),
        ],
      );
    }

    if (state.isBinary) {
      return _StateMessage(
        children: [
          Icon(Icons.insert_drive_file_outlined, size: 48, color: tokens.t3),
          const SizedBox(height: 16),
          Text(
            l10n.mdBinaryFile,
            textAlign: TextAlign.center,
            style: tokens.textSub.copyWith(color: tokens.t2),
          ),
        ],
      );
    }

    if (state.content.trim().isEmpty) {
      return _StateMessage(
        children: [
          Icon(Icons.article_outlined, size: 48, color: tokens.t3),
          const SizedBox(height: 16),
          Text(
            l10n.mdEmpty,
            textAlign: TextAlign.center,
            style: tokens.textSub.copyWith(color: tokens.t2),
          ),
        ],
      );
    }

    return Column(
      children: [
        if (state.isTruncated) _buildTruncatedBanner(context, l10n),
        Expanded(
          child: showRendered
              ? _buildRenderedView(context, state, isDark)
              : _buildRawView(context, state),
        ),
      ],
    );
  }

  Widget _buildTruncatedBanner(BuildContext context, AppLocalizations l10n) {
    final tokens = context.mux;
    return Container(
      width: double.infinity,
      color: tokens.warnTint,
      padding: const EdgeInsets.symmetric(
        horizontal: MuxSpacing.pagePad,
        vertical: MuxSpacing.gapSm,
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: tokens.warn),
          const SizedBox(width: MuxSpacing.gapSm),
          Expanded(
            child: Text(
              l10n.mdTruncatedMessage,
              style: tokens.textMeta.copyWith(color: tokens.t2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRenderedView(
    BuildContext context,
    MarkdownPreviewState state,
    bool isDark,
  ) {
    return SingleChildScrollView(
      key: MarkdownScrollKeys.renderedScrollKey,
      controller: renderedController,
      padding: const EdgeInsets.all(MuxSpacing.pagePad),
      child: MarkdownBody(
        data: state.content,
        builders: {'code': MarkdownCodeElementBuilder(isDark: isDark)},
        imageBuilder: (uri, title, alt) =>
            _buildImage(context, uri, title, alt),
        onTapLink: markdownOnTapLink,
      ),
    );
  }

  Widget _buildRawView(BuildContext context, MarkdownPreviewState state) {
    final tokens = context.mux;
    return SingleChildScrollView(
      key: MarkdownScrollKeys.rawScrollKey,
      controller: rawController,
      padding: const EdgeInsets.all(MuxSpacing.pagePad),
      child: SelectableText(
        state.content,
        style: AppTheme.monoTextStyle.copyWith(
          fontSize: tokens.textMeta.fontSize,
          height: tokens.textMeta.height,
          color: tokens.t1,
        ),
      ),
    );
  }

  Widget _buildImage(
    BuildContext context,
    Uri uri,
    String? title,
    String? alt,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.mux;
    final label = (alt != null && alt.isNotEmpty) ? alt : title;
    final resolution = SftpMarkdownImage.resolveImage(
      uri: uri,
      mdBaseDirectory: mdBaseDirectory,
    );
    switch (resolution.kind) {
      case MarkdownImageResolvedKind.sftp:
        return SftpMarkdownImage(path: resolution.sftpPath!, alt: label);
      case MarkdownImageResolvedKind.network:
        return Image.network(
          resolution.networkUri!.toString(),
          semanticLabel: label,
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : Semantics(
                  label: label,
                  image: true,
                  child: SizedBox(
                    width: 120,
                    height: 60,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tokens.accent,
                        ),
                      ),
                    ),
                  ),
                ),
          errorBuilder: (context, error, stackTrace) =>
              SftpMarkdownImage.placeholder(
                alt: alt,
                title: title,
                isDark: isDark,
                icon: Icons.image_not_supported,
              ),
        );
      case MarkdownImageResolvedKind.denied:
        return SftpMarkdownImage.placeholder(
          alt: alt,
          title: title,
          isDark: isDark,
        );
    }
  }
}

void markdownOnTapLink(String text, String? href, String title) {
  if (href == null) return;
  final uri = tryParseExternalHttpUri(href);
  if (uri == null) return;
  launchExternalUri(uri);
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}
