import 'package:flutter/material.dart';

import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_press.dart';
import '../../../widgets/mux_text_field.dart';

class PathBar extends StatefulWidget {
  final String currentPath;
  final ValueChanged<String> onPathSelected;

  const PathBar({
    super.key,
    required this.currentPath,
    required this.onPathSelected,
  });

  @override
  State<PathBar> createState() => _PathBarState();
}

class _PathBarState extends State<PathBar> {
  bool _isEditing = false;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentPath);
  }

  @override
  void didUpdateWidget(PathBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentPath != widget.currentPath && !_isEditing) {
      _controller.text = widget.currentPath;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Container(
      width: double.infinity,
      height: MuxSizes.ctlH,
      decoration: BoxDecoration(
        color: tokens.bg3,
        border: Border(bottom: BorderSide(color: tokens.l1)),
      ),
      child: _isEditing ? _buildEditMode(context) : _buildBreadcrumb(context),
    );
  }

  Widget _buildBreadcrumb(BuildContext context) {
    final tokens = context.mux;
    final segments = _pathSegments(widget.currentPath);
    final lastIndex = segments.length - 1;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => setState(() => _isEditing = true),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        child: Row(
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: tokens.t4,
                  ),
                ),
              MuxPress(
                borderRadius: MuxRadii.rChip,
                semanticLabel: segments[i].label,
                onTap: () => widget.onPathSelected(segments[i].path),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: MuxSizes.ctlH,
                    minHeight: MuxSizes.ctlH,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Center(
                      child: Text(
                        segments[i].label,
                        maxLines: 1,
                        style: tokens.textSub.copyWith(
                          color: i == lastIndex ? tokens.t1 : tokens.t3,
                          fontWeight: i == lastIndex
                              ? FontWeight.w600
                              : FontWeight.w400,
                          letterSpacing: -0.30,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEditMode(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: MuxTextField(
              controller: _controller,
              autofocus: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              onSubmitted: (value) {
                setState(() => _isEditing = false);
                if (value.isNotEmpty) {
                  widget.onPathSelected(value);
                }
              },
            ),
          ),
          const SizedBox(width: 4),
          MuxIconButton(
            icon: Icons.close,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            iconSize: 20,
            onPressed: () {
              setState(() => _isEditing = false);
              _controller.text = widget.currentPath;
            },
          ),
        ],
      ),
    );
  }

  List<_PathSegment> _pathSegments(String path) {
    final segments = <_PathSegment>[_PathSegment(label: '/', path: '/')];

    final parts = path.split('/').where((p) => p.isNotEmpty).toList();
    for (var i = 0; i < parts.length; i++) {
      final fullPath = '/${parts.sublist(0, i + 1).join('/')}';
      segments.add(_PathSegment(label: parts[i], path: fullPath));
    }

    return segments;
  }
}

class _PathSegment {
  final String label;
  final String path;

  const _PathSegment({required this.label, required this.path});
}
