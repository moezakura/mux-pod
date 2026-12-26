import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/connection_provider.dart';
import '../../providers/key_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/backend/backend_type.dart';
import '../../services/connection/proxy_config.dart' show maxProxyHops;
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_toast.dart';
import '../../widgets/mux_top_bar.dart';
import 'connection_form_auth_section.dart';
import 'connection_form_saver.dart';
import 'connection_form_server_section.dart';
import 'connection_form_tester.dart';
import 'connection_form_values.dart';
import 'connection_keepalive_section.dart';
import 'connection_proxy_section.dart';

export 'connection_form_tester.dart'
    show connectionFormSshClientFactoryProvider;

/// 接続編集画面（composition root）。
///
/// フォーム状態（controller・選択値）の単一所有者として、入力値の
/// 収集・接続テスト・保存をオーケストレーションする。
/// セクション表示は [ConnectionServerSection] / [ConnectionAuthSection] へ、
/// 接続テスト実行は [ConnectionTester] へ、保存は [ConnectionSaver] へ委譲する。
class ConnectionFormScreen extends ConsumerStatefulWidget {
  final String? connectionId;

  const ConnectionFormScreen({super.key, this.connectionId});

  bool get isEditing => connectionId != null;

  @override
  ConsumerState<ConnectionFormScreen> createState() =>
      _ConnectionFormScreenState();
}

class _ProxyHopRow {
  final hostController = TextEditingController();
  final portController = TextEditingController(text: '22');
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  /// 認証方式（`'password'` | `'key'`）。
  String authMethod = 'password';

  /// 鍵認証時に選択された鍵 ID。
  String? selectedKeyId;

  void dispose() {
    hostController.dispose();
    portController.dispose();
    usernameController.dispose();
    passwordController.dispose();
  }
}

class _ConnectionFormScreenState extends ConsumerState<ConnectionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '22');
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _multiplexerPathController = TextEditingController();
  final _deepLinkIdController = TextEditingController();

  final _forwardHostController = TextEditingController();
  final _forwardPortController = TextEditingController();
  final _keepaliveController = TextEditingController();

  /// hop 動的行（チェーン順・上限 [maxProxyHops]）。
  final List<_ProxyHopRow> _hopRows = [_ProxyHopRow()];

  /// ジャンプホスト経由スイッチ。
  bool _proxyEnabled = false;

  String _authMethod = 'password';
  String? _selectedKeyId;
  bool _isSaving = false;
  bool _isTesting = false;
  bool _obscurePassword = true;

  /// 選択中の backend（Tmux / Herdr）。
  BackendType _backend = BackendType.tmux;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _loadExistingConnection();
    }
  }

  void _loadExistingConnection() {
    final connection = ref
        .read(connectionsProvider.notifier)
        .getById(widget.connectionId!);
    if (connection != null) {
      _nameController.text = connection.name;
      _hostController.text = connection.host;
      _portController.text = connection.port.toString();
      _usernameController.text = connection.username;
      _authMethod = connection.authMethod;
      _selectedKeyId = connection.keyId;
      _backend = connection.multiplexer.backend;
      _multiplexerPathController.text =
          connection.multiplexer.executablePath ?? '';
      _deepLinkIdController.text = connection.deepLinkId ?? '';

      // ジャンプホスト設定の逆流（hop 行の復元含む・🤝2）。
      final proxy = connection.proxy;
      if (proxy != null) {
        _proxyEnabled = true;
        final rows = proxy.hops
            .map(
              (hop) => _ProxyHopRow()
                ..hostController.text = hop.host
                ..portController.text = hop.port.toString()
                ..usernameController.text = hop.username
                ..authMethod = hop.authMethod
                ..selectedKeyId = hop.keyId,
            )
            .toList();
        if (rows.isNotEmpty) {
          _disposeHopRows();
          _hopRows
            ..clear()
            ..addAll(rows);
        }
        _forwardHostController.text = proxy.forwardHost ?? '';
        _forwardPortController.text = proxy.forwardPort?.toString() ?? '';
      }
      // keepalive の逆流（🤝3・空欄 = 未設定）。
      _keepaliveController.text =
          connection.keepAliveTimeoutSeconds?.toString() ?? '';
    }
  }

  void _disposeHopRows() {
    for (final row in _hopRows) {
      row.dispose();
    }
  }

  /// hop 行を追加する（上限 [maxProxyHops]）。
  void _addHopRow() {
    if (_hopRows.length >= maxProxyHops) return;
    setState(() => _hopRows.add(_ProxyHopRow()));
  }

  /// hop 行を削除する（最小 1 行は維持）。
  void _removeHopRow(int index) {
    if (_hopRows.length <= 1) return;
    setState(() {
      _hopRows[index].dispose();
      _hopRows.removeAt(index);
    });
  }

  /// hop 全行の生入力を収集する（テスト・保存で共通の集約点）。
  List<ProxyHopInput> _collectHopInputs() {
    return _hopRows
        .map(
          (row) => ProxyHopInput(
            hostText: row.hostController.text,
            portText: row.portController.text,
            usernameText: row.usernameController.text,
            authMethod: row.authMethod,
            passwordText: row.passwordController.text,
            keyId: row.selectedKeyId,
          ),
        )
        .toList();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _multiplexerPathController.dispose();
    _deepLinkIdController.dispose();
    _forwardHostController.dispose();
    _forwardPortController.dispose();
    _keepaliveController.dispose();
    _disposeHopRows();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keysState = ref.watch(keysProvider);
    final tokens = context.mux;

    return Scaffold(
      backgroundColor: tokens.bg2,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConnectionServerSection(
                      nameController: _nameController,
                      hostController: _hostController,
                      portController: _portController,
                      usernameController: _usernameController,
                      multiplexerPathController: _multiplexerPathController,
                      deepLinkIdController: _deepLinkIdController,
                      backend: _backend,
                      onBackendChanged: (backend) =>
                          setState(() => _backend = backend),
                      onHostChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: 24),
                    ConnectionAuthSection(
                      keysState: keysState,
                      isEditing: widget.isEditing,
                      authMethod: _authMethod,
                      selectedKeyId: _selectedKeyId,
                      obscurePassword: _obscurePassword,
                      passwordController: _passwordController,
                      onAuthMethodChanged: (method) =>
                          setState(() => _authMethod = method),
                      onObscurePasswordChanged: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      onKeySelected: (keyId) =>
                          setState(() => _selectedKeyId = keyId),
                    ),
                    const SizedBox(height: 24),
                    ConnectionProxySection(
                      keysState: keysState,
                      isEditing: widget.isEditing,
                      enabled: _proxyEnabled,
                      hopRows: List<ProxyHopRowData>.generate(
                        _hopRows.length,
                        (i) => ProxyHopRowData(
                          index: i,
                          hostController: _hopRows[i].hostController,
                          portController: _hopRows[i].portController,
                          usernameController: _hopRows[i].usernameController,
                          passwordController: _hopRows[i].passwordController,
                          authMethod: _hopRows[i].authMethod,
                          selectedKeyId: _hopRows[i].selectedKeyId,
                        ),
                      ),
                      forwardHostController: _forwardHostController,
                      forwardPortController: _forwardPortController,
                      onEnabledChanged: (enabled) =>
                          setState(() => _proxyEnabled = enabled),
                      onHopAdded: _addHopRow,
                      onHopRemoved: _removeHopRow,
                      onHopAuthChanged: (index, method) => setState(() {
                        _hopRows[index].authMethod = method;
                      }),
                      onHopKeySelected: (index, keyId) => setState(() {
                        _hopRows[index].selectedKeyId = keyId;
                      }),
                    ),
                    const SizedBox(height: 24),
                    ConnectionKeepaliveSection(
                      controller: _keepaliveController,
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildBottomAction(),
        ],
      ),
    );
  }

  MuxTopBar _buildAppBar() {
    final l10n = context.l10n;
    final tokens = context.mux;
    final maxBarWidth = MediaQuery.sizeOf(context).width * 0.30;
    final availableLabelWidth = maxBarWidth - 12 - 22;
    final painter = TextPainter(
      text: TextSpan(text: l10n.connCancel, style: tokens.textBody),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final labelFits = painter.width <= availableLabelWidth;
    painter.dispose();
    return MuxTopBar(
      title: widget.isEditing ? l10n.connEditTitle : l10n.connAddTitle,
      leading: MuxTopBarBackButton(
        label: labelFits ? l10n.connCancel : null,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildBottomAction() {
    final tokens = context.mux;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        MuxSpacing.pagePad,
        MuxSpacing.cardIn,
        MuxSpacing.pagePad,
        MuxSpacing.cardIn,
      ),
      decoration: BoxDecoration(
        color: tokens.bg2,
        border: Border(top: BorderSide(color: tokens.l1)),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final labelStyle = tokens.textSub.copyWith(
              fontWeight: FontWeight.w500,
            );
            final textScaler = MediaQuery.textScalerOf(context);
            final direction = Directionality.of(context);
            double measure(String label) {
              final painter = TextPainter(
                text: TextSpan(text: label, style: labelStyle),
                maxLines: 1,
                textDirection: direction,
                textScaler: textScaler,
              )..layout();
              final width = painter.width;
              painter.dispose();
              return width;
            }

            final testWidth = measure(l10n.connTestConnection);
            final saveWidth = measure(l10n.connSave);
            final widest = testWidth > saveWidth ? testWidth : saveWidth;
            final half = (constraints.maxWidth - MuxSpacing.touchGap) / 2;
            final stack = half < widest + MuxSpacing.cardIn * 2 + 4;

            final testButton = MuxButton(
              label: l10n.connTestConnection,
              variant: MuxButtonVariant.default_,
              expanded: true,
              busy: _isTesting,
              minHeight: 50,
              onPressed: (_isTesting || _isSaving) ? null : _testConnection,
            );
            final saveButton = MuxButton(
              label: l10n.connSave,
              variant: MuxButtonVariant.primary,
              expanded: true,
              busy: _isSaving,
              minHeight: 50,
              onPressed: (_isTesting || _isSaving) ? null : _save,
            );

            if (stack) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  testButton,
                  const SizedBox(height: MuxSpacing.gapSm),
                  saveButton,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: testButton),
                const SizedBox(width: MuxSpacing.touchGap),
                Expanded(child: saveButton),
              ],
            );
          },
        ),
      ),
    );
  }

  BuildContext? _firstInvalidFieldContext() {
    BuildContext? result;
    void visit(Element element) {
      if (result != null) return;
      if (element is StatefulElement) {
        final state = element.state;
        if (state is FormFieldState && state.hasError) {
          result = element;
          return;
        }
      }
      element.visitChildren(visit);
    }

    _formKey.currentContext?.visitChildElements(visit);
    return result;
  }

  Future<void> _revealFirstError() async {
    final target = _firstInvalidFieldContext();
    if (target == null || !mounted) return;
    await Scrollable.ensureVisible(
      target,
      alignment: 0.12,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: MuxMotion.out,
    );
  }

  Future<void> _testConnection() async {
    if (_isSaving || _isTesting) return;
    final l10n = context.l10n;
    if (!_formKey.currentState!.validate()) {
      await _revealFirstError();
      return;
    }

    setState(() => _isTesting = true);

    final values = ConnectionFormValues.fromControllers(
      nameController: _nameController,
      hostController: _hostController,
      portController: _portController,
      usernameController: _usernameController,
      passwordController: _passwordController,
      multiplexerPathController: _multiplexerPathController,
      deepLinkIdController: _deepLinkIdController,
      authMethod: _authMethod,
      keyId: _selectedKeyId,
      backend: _backend,
      proxyEnabled: _proxyEnabled,
      proxyHops: _collectHopInputs(),
      forwardHostText: _forwardHostController.text,
      forwardPortText: _forwardPortController.text,
      keepaliveText: _keepaliveController.text,
    );

    final sshClientFactory = ref.read(connectionFormSshClientFactoryProvider);
    final result = await const ConnectionTester().run(
      sshClientFactory: sshClientFactory,
      values: values,
      l10n: l10n,
      connectionId: widget.connectionId,
      globalKeepAliveTimeoutSeconds: ref
          .read(settingsProvider)
          .keepAliveTimeoutSeconds,
    );

    if (mounted) {
      setState(() => _isTesting = false);
      _showConnectionTestResult(result, l10n);
    }
  }

  void _showConnectionTestResult(
    ConnectionTestResult result,
    AppLocalizations l10n,
  ) {
    if (result.errorMessage != null) {
      showMuxToast(
        context,
        message: result.errorMessage!,
        tone: MuxTone.bad,
        duration: const Duration(seconds: 4),
      );
    } else if (_backend == BackendType.herdr) {
      final message = result.herdrReady
          ? l10n.connTestSuccessHerdr
          : l10n.connTestSuccessWarning(
              result.herdrWarning ?? l10n.connHerdrNotFound,
            );
      showMuxToast(
        context,
        message: message,
        tone: result.herdrReady ? MuxTone.ok : MuxTone.warn,
        duration: const Duration(seconds: 3),
      );
    } else {
      final message = result.tmuxInstalled
          ? l10n.connTestSuccessTmux
          : l10n.connTestSuccessWarning(
              result.tmuxWarning ?? l10n.connTmuxNotFound,
            );
      showMuxToast(
        context,
        message: message,
        tone: result.tmuxInstalled ? MuxTone.ok : MuxTone.warn,
        duration: const Duration(seconds: 3),
      );
    }
  }

  Future<void> _save() async {
    if (_isSaving || _isTesting) return;
    developer.log('_save() called', name: 'ConnectionForm');

    if (!_formKey.currentState!.validate()) {
      developer.log('Form validation failed', name: 'ConnectionForm');
      await _revealFirstError();
      return;
    }

    setState(() => _isSaving = true);
    developer.log('Starting save process...', name: 'ConnectionForm');

    try {
      final connectionId = widget.connectionId ?? const Uuid().v4();
      developer.log(
        'Connection ID: $connectionId (isEditing: ${widget.isEditing})',
        name: 'ConnectionForm',
      );

      final values = ConnectionFormValues.fromControllers(
        nameController: _nameController,
        hostController: _hostController,
        portController: _portController,
        usernameController: _usernameController,
        passwordController: _passwordController,
        multiplexerPathController: _multiplexerPathController,
        deepLinkIdController: _deepLinkIdController,
        authMethod: _authMethod,
        keyId: _selectedKeyId,
        backend: _backend,
        proxyEnabled: _proxyEnabled,
        proxyHops: _collectHopInputs(),
        forwardHostText: _forwardHostController.text,
        forwardPortText: _forwardPortController.text,
        keepaliveText: _keepaliveController.text,
      );

      final notifier = ref.read(connectionsProvider.notifier);
      await const ConnectionSaver().save(
        connectionId: connectionId,
        isEditing: widget.isEditing,
        values: values,
        notifier: notifier,
      );

      developer.log(
        'Save completed, popping navigator...',
        name: 'ConnectionForm',
      );
      if (mounted) {
        Navigator.of(context).pop(true);
        developer.log('Navigator popped', name: 'ConnectionForm');
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error saving connection: $e',
        name: 'ConnectionForm',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.connSaveError('$e'),
          tone: MuxTone.bad,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
        developer.log('_isSaving set to false', name: 'ConnectionForm');
      }
    }
  }
}
