import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/backend/backend_type.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_segmented_control.dart';
import 'connection_form_components.dart';

class ConnectionServerSection extends StatelessWidget {
  const ConnectionServerSection({
    super.key,
    required this.nameController,
    required this.hostController,
    required this.portController,
    required this.usernameController,
    required this.multiplexerPathController,
    required this.deepLinkIdController,
    required this.backend,
    required this.onBackendChanged,
    required this.onHostChanged,
  });

  final TextEditingController nameController;
  final TextEditingController hostController;
  final TextEditingController portController;
  final TextEditingController usernameController;
  final TextEditingController multiplexerPathController;
  final TextEditingController deepLinkIdController;

  final BackendType backend;
  final ValueChanged<BackendType> onBackendChanged;
  final VoidCallback onHostChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    final isHerdr = backend == BackendType.herdr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConnectionSectionHeader(title: l10n.connSectionServer),
        ConnectionFieldLabel(label: l10n.connFieldConnectionName),
        const SizedBox(height: 8),
        ConnectionTextField(
          controller: nameController,
          hintText: l10n.connNameHint,
          semanticsLabel: l10n.connFieldConnectionName,
          prefixIcon: Icon(Icons.label_outline, color: tokens.t3, size: 20),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return l10n.connNameRequired;
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        ConnectionFieldLabel(label: l10n.connFieldHost),
        const SizedBox(height: 8),
        ConnectionTextField(
          controller: hostController,
          hintText: l10n.connHostHint,
          semanticsLabel: l10n.connFieldHost,
          keyboardType: TextInputType.url,
          suffixIcon: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: MuxStatusDot(
                tone: hostController.text.isNotEmpty
                    ? MuxTone.ok
                    : MuxTone.muted,
                size: 8,
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return l10n.connHostRequired;
            }
            return null;
          },
          onChanged: (_) => onHostChanged(),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConnectionFieldLabel(label: l10n.connFieldPort),
                  const SizedBox(height: 8),
                  ConnectionTextField(
                    controller: portController,
                    hintText: '22',
                    semanticsLabel: l10n.connFieldPort,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return l10n.connPortRequired;
                      }
                      final port = int.tryParse(value);
                      if (port == null || port < 1 || port > 65535) {
                        return l10n.connPortInvalid;
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConnectionFieldLabel(label: l10n.connFieldUsername),
                  const SizedBox(height: 8),
                  ConnectionTextField(
                    controller: usernameController,
                    hintText: 'root',
                    semanticsLabel: l10n.connFieldUsername,
                    prefixIcon: Icon(
                      Icons.person_outline,
                      color: tokens.t3,
                      size: 20,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return l10n.connUsernameRequired;
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ConnectionFieldLabel(label: l10n.connFieldBackend),
        const SizedBox(height: 8),
        MuxSegmentedControl(
          segments: [
            MuxSegment(
              label: 'Tmux',
              selected: backend == BackendType.tmux,
              onTap: () => onBackendChanged(BackendType.tmux),
            ),
            MuxSegment(
              label: 'Herdr',
              selected: backend == BackendType.herdr,
              onTap: () => onBackendChanged(BackendType.herdr),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ConnectionFieldLabel(
          label: isHerdr
              ? l10n.connFieldHerdrPath
              : l10n.connFieldMultiplexerPath,
        ),
        const SizedBox(height: 8),
        ConnectionTextField(
          controller: multiplexerPathController,
          hintText: isHerdr
              ? l10n.connMultiplexerPathHint('/usr/local/bin/herdr')
              : l10n.connMultiplexerPathHint('/usr/bin/tmux'),
          semanticsLabel: isHerdr
              ? l10n.connFieldHerdrPath
              : l10n.connFieldMultiplexerPath,
          prefixIcon: Icon(Icons.terminal_outlined, color: tokens.t3, size: 20),
          validator: (value) {
            if (value != null && value.isNotEmpty && !value.startsWith('/')) {
              return isHerdr
                  ? l10n.connAbsolutePathRequired('/usr/local/bin/herdr')
                  : l10n.connAbsolutePathRequired('/usr/bin/tmux');
            }
            return null;
          },
        ),
        const SizedBox(height: 6),
        Text(
          l10n.connLeaveEmptyForAutoDetect,
          style: tokens.textMeta.copyWith(color: tokens.t3),
        ),
        const SizedBox(height: 16),
        ConnectionFieldLabel(label: l10n.connFieldDeepLinkId),
        const SizedBox(height: 4),
        Text(
          l10n.connDeepLinkIdDescription,
          style: tokens.textMeta.copyWith(color: tokens.t3),
        ),
        const SizedBox(height: 8),
        ConnectionTextField(
          controller: deepLinkIdController,
          hintText: l10n.connDeepLinkIdHint,
          semanticsLabel: l10n.connFieldDeepLinkId,
          autocorrect: false,
          enableSuggestions: false,
          prefixIcon: Icon(Icons.link, color: tokens.t3, size: 20),
          validator: (value) {
            if (value != null && value.isNotEmpty && value.contains(' ')) {
              return l10n.connDeepLinkIdNoSpaces;
            }
            return null;
          },
        ),
      ],
    );
  }
}
