import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/backend/backend_type.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConnectionSectionHeader(title: l10n.connSectionServer),
        Container(
          decoration: BoxDecoration(
            color: tokens.bg3,
            borderRadius: BorderRadius.circular(MuxRadii.rPanel),
            border: Border.all(color: tokens.l1),
          ),
          padding: const EdgeInsets.all(MuxSpacing.gapLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConnectionFieldLabel(label: l10n.connFieldConnectionName),
              const SizedBox(height: 8),
              ConnectionTextField(
                controller: nameController,
                hintText: l10n.connNameHint,
                prefixIcon: Icon(
                  Icons.label_outline,
                  color: tokens.t3,
                  size: 20,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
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
                  if (value == null || value.isEmpty) {
                    return l10n.connHostRequired;
                  }
                  return null;
                },
                onChanged: (_) => onHostChanged(),
              ),
              const SizedBox(height: 16),
              Row(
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
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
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
                          prefixIcon: Icon(
                            Icons.person_outline,
                            color: tokens.t3,
                            size: 20,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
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
              Row(
                children: [
                  Expanded(
                    child: MuxButton(
                      label: 'Tmux',
                      variant: backend == BackendType.tmux
                          ? MuxButtonVariant.primary
                          : MuxButtonVariant.default_,
                      expanded: true,
                      onPressed: () => onBackendChanged(BackendType.tmux),
                    ),
                  ),
                  const SizedBox(width: MuxSpacing.gapSm),
                  Expanded(
                    child: MuxButton(
                      label: 'Herdr',
                      variant: backend == BackendType.herdr
                          ? MuxButtonVariant.primary
                          : MuxButtonVariant.default_,
                      expanded: true,
                      onPressed: () => onBackendChanged(BackendType.herdr),
                    ),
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
                prefixIcon: Icon(
                  Icons.terminal_outlined,
                  color: tokens.t3,
                  size: 20,
                ),
                validator: (value) {
                  if (value != null &&
                      value.isNotEmpty &&
                      !value.startsWith('/')) {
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
                prefixIcon: Icon(Icons.link, color: tokens.t3, size: 20),
                validator: (value) {
                  if (value != null &&
                      value.isNotEmpty &&
                      value.contains(' ')) {
                    return l10n.connDeepLinkIdNoSpaces;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
