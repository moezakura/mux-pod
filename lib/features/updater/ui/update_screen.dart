import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/version_info.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_switch.dart';
import '../../../widgets/mux_top_bar.dart';
import '../update_controller.dart';
import 'update_messages.dart';

/// Software update page: status, release notes, verification, install.
class UpdateScreen extends ConsumerWidget {
  const UpdateScreen({super.key, this.backLabel});

  final String? backLabel;

  static Route<void> route({String? backLabel}) =>
      MaterialPageRoute(builder: (_) => UpdateScreen(backLabel: backLabel));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(updateControllerProvider);
    final controller = ref.read(updateControllerProvider.notifier);
    final release = state.release;
    final lastChecked = state.lastChecked;

    final tokens = context.mux;
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + MuxSpacing.gapLg * 2;

    return Scaffold(
      appBar: MuxTopBar(
        title: l10n.updaterTitle,
        leading: MuxTopBarBackButton(label: backLabel),
      ),
      body: ListView(
        padding: EdgeInsets.only(top: MuxSpacing.gapMd, bottom: bottomInset),
        children: [
          MuxSection(
            children: [
              MuxRow(
                leading: const Icon(Icons.info_outline),
                title: l10n.settingsVersion,
                subtitle: VersionInfo.version,
              ),
            ],
          ),
          _StatusCard(state: state),
          MuxSection(
            children: [
              MuxRow(
                leading: const Icon(Icons.update),
                title: l10n.updaterAutoCheck,
                subtitle: l10n.updaterAutoCheckDescription,
                trailing: MuxSwitch(
                  value: state.autoCheck,
                  semanticLabel: l10n.updaterAutoCheck,
                  onChanged: controller.setAutoCheck,
                ),
              ),
              MuxRow(
                leading: const Icon(Icons.schedule),
                title: lastChecked == null
                    ? l10n.updaterNeverChecked
                    : l10n.updaterLastChecked(
                        DateFormat.yMMMd().add_jm().format(lastChecked),
                      ),
                subtitle: l10n.updaterSource(controller.source.repo),
              ),
            ],
          ),
          if (release != null && release.notes.trim().isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MuxSpacing.pagePad,
                MuxSpacing.gapLg,
                MuxSpacing.pagePad,
                MuxSpacing.gapSm,
              ),
              child: Text(
                l10n.updaterReleaseNotes(release.tag),
                style: tokens.textSection,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MuxSpacing.pagePad,
                0,
                MuxSpacing.pagePad,
                MuxSpacing.gapLg,
              ),
              child: MarkdownBody(
                data: release.notes,
                onTapLink: (_, href, _) => _open(href),
              ),
            ),
          ],
          if (release != null)
            MuxSection(
              children: [
                MuxRow(
                  leading: const Icon(Icons.open_in_new),
                  title: l10n.updaterViewOnGitHub,
                  onTap: () => _open(release.htmlUrl.toString()),
                ),
              ],
            ),
        ],
      ),
    );
  }

  static Future<void> _open(String? href) async {
    final uri = href == null ? null : Uri.tryParse(href);
    if (uri == null || uri.scheme != 'https') return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.state});

  final UpdateState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tokens = context.mux;
    final controller = ref.read(updateControllerProvider.notifier);
    final tag = state.release?.tag ?? '';

    final (IconData icon, String title) = switch (state.phase) {
      UpdatePhase.unsupported ||
      UpdatePhase.idle => (Icons.system_update, l10n.updaterTitle),
      UpdatePhase.checking => (Icons.sync, l10n.updaterChecking),
      UpdatePhase.upToDate => (
        Icons.check_circle_outline,
        l10n.updaterUpToDate,
      ),
      UpdatePhase.available => (
        Icons.new_releases_outlined,
        l10n.updaterAvailable(tag),
      ),
      UpdatePhase.downloading => (
        Icons.download,
        l10n.updaterDownloading(((state.progress ?? 0) * 100).round()),
      ),
      UpdatePhase.verifying => (Icons.verified_outlined, l10n.updaterVerifying),
      UpdatePhase.ready => (Icons.verified, l10n.updaterReady(tag)),
      UpdatePhase.installing => (Icons.install_mobile, l10n.updaterInstalling),
      UpdatePhase.failed => (Icons.error_outline, l10n.updaterFailed),
    };

    final error = state.error;
    final report = state.report;
    final statusColor = switch (state.phase) {
      UpdatePhase.failed => tokens.bad,
      UpdatePhase.upToDate || UpdatePhase.ready => tokens.ok,
      _ => tokens.accent,
    };

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: MuxSpacing.pagePad,
        vertical: MuxSpacing.gapMd,
      ),
      padding: const EdgeInsets.all(MuxSpacing.gapLg),
      decoration: BoxDecoration(
        color: tokens.bg4,
        borderRadius: BorderRadius.circular(MuxRadii.rCard),
        border: Border.all(color: tokens.l1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: statusColor),
              const SizedBox(width: MuxSpacing.touchGap),
              Expanded(
                child: Text(
                  title,
                  style: tokens.textSub.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (state.phase == UpdatePhase.downloading) ...[
            const SizedBox(height: MuxSpacing.touchGap),
            LinearProgressIndicator(
              value: state.progress,
              color: tokens.accentFill,
              backgroundColor: tokens.fill3,
              minHeight: 4,
              borderRadius: BorderRadius.circular(2),
              semanticsLabel: l10n.updaterDownloading(
                ((state.progress ?? 0) * 100).round(),
              ),
            ),
          ],
          if (state.phase == UpdatePhase.checking ||
              state.phase == UpdatePhase.verifying) ...[
            const SizedBox(height: MuxSpacing.touchGap),
            LinearProgressIndicator(
              color: tokens.accentFill,
              backgroundColor: tokens.fill3,
              minHeight: 4,
              borderRadius: BorderRadius.circular(2),
              semanticsLabel: title,
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              updateErrorMessage(l10n, error),
              style: tokens.textBody.copyWith(color: tokens.badInk),
            ),
          ],
          if (report != null) ...[
            const SizedBox(height: 8),
            _Check(
              ok: true,
              text: report.keyRotated
                  ? l10n.updaterCheckSignatureRotated
                  : l10n.updaterCheckSignature,
            ),
            _Check(ok: true, text: l10n.updaterCheckVersion),
            _Check(
              ok: report.checksumVerified,
              text: report.checksumVerified
                  ? l10n.updaterCheckChecksum
                  : l10n.updaterCheckChecksumMissing,
            ),
          ],
          if (state.needsInstallPermission) ...[
            const SizedBox(height: 8),
            Text(
              l10n.updaterInstallPermission,
              style: tokens.textBody.copyWith(color: tokens.warnInk),
            ),
          ],
          const SizedBox(height: MuxSpacing.touchGap),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: MuxSpacing.gapSm,
            runSpacing: MuxSpacing.gapSm,
            children: switch (state.phase) {
              UpdatePhase.unsupported => const [],
              UpdatePhase.idle || UpdatePhase.upToDate => [
                MuxButton(
                  label: l10n.updaterCheckNow,
                  variant: MuxButtonVariant.primary,
                  onPressed: controller.check,
                ),
              ],
              UpdatePhase.available => [
                MuxButton(
                  label: l10n.updaterDownload,
                  variant: MuxButtonVariant.primary,
                  onPressed: controller.download,
                ),
              ],
              UpdatePhase.downloading => [
                MuxButton(
                  label: l10n.updaterCancel,
                  variant: MuxButtonVariant.quiet,
                  onPressed: controller.cancelDownload,
                ),
              ],
              UpdatePhase.ready => [
                MuxButton(
                  label: l10n.updaterInstall,
                  variant: MuxButtonVariant.primary,
                  onPressed: controller.install,
                ),
              ],
              UpdatePhase.failed => [
                MuxButton(
                  label: l10n.updaterRetry,
                  variant: MuxButtonVariant.primary,
                  onPressed: controller.retry,
                ),
              ],
              UpdatePhase.checking ||
              UpdatePhase.verifying ||
              UpdatePhase.installing => const [],
            },
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.ok, required this.text});

  final bool ok;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check : Icons.remove,
            size: 18,
            color: ok ? tokens.ok : tokens.t4,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: tokens.textBody)),
        ],
      ),
    );
  }
}
