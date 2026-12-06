/// Cuts captured pane content down to what is on the screen.
library;

final RegExp _sgr = RegExp(r'\x1b\[[0-9;:]*m');

/// Returns the last [rows] lines of [content].
///
/// tmux keeps the shell history from before a full-screen app started, and
/// that would sit between a swipe and the app. Colour and style sequences from
/// the dropped lines are replayed, since tmux only emits them on change.
String lastScreenRows(String content, int rows) {
  if (rows <= 0) return content;
  var start = content.length;
  for (var i = 0; i < rows; i++) {
    start = start == 0 ? -1 : content.lastIndexOf('\n', start - 1);
    if (start < 0) return content;
  }
  final styles = [
    for (final m in _sgr.allMatches(content.substring(0, start))) m[0]!,
  ];
  final reset = styles.lastIndexWhere((s) => s == '\x1b[0m' || s == '\x1b[m');
  return styles.skip(reset < 0 ? 0 : reset).join() +
      content.substring(start + 1);
}
