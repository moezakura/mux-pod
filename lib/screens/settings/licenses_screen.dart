import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/version_info.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_top_bar.dart';

/// ライセンス一覧画面
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key, this.licenseSource});

  final Stream<LicenseEntry> Function()? licenseSource;

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

/// パッケージごとのライセンス束（LicensePage と同じ帰属単位）。
class _LicenseData {
  final List<LicenseEntry> _licenses = [];
  final Map<String, List<int>> _bindings = {};
  final List<String> packages = [];
  String? _firstPackage;

  void addLicense(LicenseEntry entry) {
    for (final package in entry.packages) {
      _addPackage(package);
      _bindings[package]!.add(_licenses.length);
    }
    _licenses.add(entry);
  }

  void _addPackage(String package) {
    if (_bindings.containsKey(package)) return;
    _bindings[package] = <int>[];
    _firstPackage ??= package;
    packages.add(package);
  }

  /// アプリ自身のパッケージを先頭に、残りは大文字小文字を無視して整列。
  void sortPackages() {
    packages.sort((a, b) {
      if (a == _firstPackage) return -1;
      if (b == _firstPackage) return 1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
  }

  List<LicenseEntry> licensesFor(String package) => [
    for (final index in _bindings[package]!) _licenses[index],
  ];
}

class _LicensesScreenState extends State<LicensesScreen> {
  late Future<_LicenseData> _data;

  @override
  void initState() {
    super.initState();
    _data = _loadLicenses();
  }

  void _reload() {
    setState(() {
      _data = _loadLicenses();
    });
  }

  Future<_LicenseData> _loadLicenses() async {
    final data = _LicenseData();
    final entries = widget.licenseSource?.call() ?? LicenseRegistry.licenses;
    await for (final entry in entries) {
      data.addLicense(entry);
    }
    return data..sortPackages();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    final materialL10n = MaterialLocalizations.of(context);
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + MuxSpacing.gapLg * 2;
    return Scaffold(
      appBar: MuxTopBar(
        title: l10n.licensesTitle,
        leading: MuxTopBarBackButton(label: l10n.settingsCategoryAbout),
      ),
      body: FutureBuilder<_LicenseData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return _LicensesSkeleton(bottomInset: bottomInset);
          }
          if (snapshot.hasError) {
            return _LicensesError(bottomInset: bottomInset, onRetry: _reload);
          }
          final data = snapshot.data ?? _LicenseData();
          return ListView.builder(
            padding: EdgeInsets.only(bottom: bottomInset),
            itemCount: data.packages.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return const _LicensesHeader();
              final packageName = data.packages[index - 1];
              final entries = data.licensesFor(packageName);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 1,
                    margin: EdgeInsets.only(left: index == 1 ? 0 : 62),
                    color: tokens.l1,
                  ),
                  MuxRow(
                    leading: const Icon(Icons.description_outlined),
                    title: packageName.isEmpty
                        ? l10n.licensesTitle
                        : packageName,
                    subtitle: materialL10n.licensesPackageDetailText(
                      entries.length,
                    ),
                    showChevron: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _LicenseDetailScreen(
                          packageName: packageName,
                          entries: entries,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _LicensesHeader extends StatelessWidget {
  const _LicensesHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, MuxSpacing.gapLg, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text('MuxPod', style: tokens.textTitle),
          ),
          const SizedBox(height: MuxSpacing.gapXs),
          Text(
            '${l10n.settingsVersion} ${VersionInfo.version}',
            style: tokens.textMeta,
          ),
          const SizedBox(height: MuxSpacing.gapXs),
          Text(l10n.licensesCopyright, style: tokens.textMeta),
        ],
      ),
    );
  }
}

class _LicensesError extends StatelessWidget {
  const _LicensesError({required this.bottomInset, required this.onRetry});

  final double bottomInset;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        MuxSpacing.pagePad,
        MuxSpacing.gapLg,
        MuxSpacing.pagePad,
        bottomInset,
      ),
      children: [
        const SizedBox(height: MuxSpacing.gapLg),
        Center(
          child: Icon(Icons.warning_amber_rounded, size: 40, color: tokens.bad),
        ),
        const SizedBox(height: MuxSpacing.gapMd),
        Text(
          l10n.licensesLoadError,
          textAlign: TextAlign.center,
          style: tokens.textSub.copyWith(
            fontWeight: FontWeight.w600,
            color: tokens.t1,
          ),
        ),
        const SizedBox(height: MuxSpacing.gapLg),
        Center(
          child: MuxButton(
            label: l10n.licensesRetry,
            icon: Icons.refresh,
            variant: MuxButtonVariant.primary,
            onPressed: onRetry,
          ),
        ),
      ],
    );
  }
}

class _LicensesSkeleton extends StatelessWidget {
  const _LicensesSkeleton({required this.bottomInset});

  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Semantics(
      label: context.l10n.licensesLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          padding: EdgeInsets.only(bottom: bottomInset),
          children: [
            for (var i = 0; i < 6; i++)
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 18, 24, 18),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: tokens.fill2,
                        borderRadius: BorderRadius.circular(MuxRadii.rChip),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Container(
                        height: 14,
                        decoration: BoxDecoration(
                          color: tokens.fill2,
                          borderRadius: BorderRadius.circular(MuxRadii.rChip),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LicenseDetailScreen extends StatelessWidget {
  const _LicenseDetailScreen({
    required this.packageName,
    required this.entries,
  });

  final String packageName;
  final List<LicenseEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    final materialL10n = MaterialLocalizations.of(context);
    final paragraphs = <LicenseParagraph?>[];
    for (final entry in entries) {
      if (paragraphs.isNotEmpty) paragraphs.add(null);
      paragraphs.addAll(entry.paragraphs);
    }
    final title = packageName.isEmpty ? l10n.licensesTitle : packageName;
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + MuxSpacing.gapLg * 2;
    return Scaffold(
      appBar: MuxTopBar(
        title: title,
        subtitle: materialL10n.licensesPackageDetailText(entries.length),
        leading: MuxTopBarBackButton(label: l10n.licensesTitle),
      ),
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          MuxSpacing.pagePad,
          MuxSpacing.gapLg,
          MuxSpacing.pagePad,
          bottomInset,
        ),
        itemCount: paragraphs.length,
        itemBuilder: (context, index) {
          final paragraph = paragraphs[index];
          if (paragraph == null) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: MuxSpacing.gapMd),
              child: Container(height: 1, color: tokens.l1),
            );
          }
          final centered = paragraph.indent == LicenseParagraph.centeredIndent;
          final indent = paragraph.indent > 0 ? paragraph.indent * 12.0 : 0.0;
          return Padding(
            padding: EdgeInsets.only(left: indent, bottom: MuxSpacing.gapSm),
            child: SelectableText(
              paragraph.text,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: tokens.textSub.copyWith(
                color: tokens.t2,
                fontWeight: centered ? FontWeight.bold : FontWeight.w400,
              ),
            ),
          );
        },
      ),
    );
  }
}
