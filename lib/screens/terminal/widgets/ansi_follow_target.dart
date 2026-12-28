/// Scroll offset that shows the newest position of the terminal.
///
/// The effective bottom is the lower of the cursor row and the last row that
/// is not blank. It goes to the lower edge of the visible area. The empty rows
/// below it do not count: a pane can have more rows than the visible area, for
/// example while the soft keyboard is open, and its last rows are then empty.
///
/// The first pane row is the upper limit of the view: the history above it
/// shows only when the user scrolls up. If the complete pane fits in the
/// visible area, the result is [maxScrollExtent].
///
/// Limit: if the last text is far below the cursor, the cursor row can be
/// above the visible area. This is deliberate. Full-screen programs can park or
/// hide the cursor away from their input area, so the end of the pane wins.
///
/// [firstPaneRow] is the number of history rows before the pane.
/// [caretRow] is the index of the cursor row in the list, -1 without a cursor.
double followTargetOffset({
  required int rowCount,
  required int firstPaneRow,
  required int caretRow,
  required bool Function(int row) isBlank,
  required double rowHeight,
  required double viewportHeight,
  required double maxScrollExtent,
}) {
  var bottom = rowCount - 1;
  while (bottom >= 0 && bottom > caretRow && isBlank(bottom)) {
    bottom--;
  }
  final paneTop = (firstPaneRow * rowHeight).clamp(0.0, maxScrollExtent);
  return ((bottom + 1) * rowHeight - viewportHeight).clamp(
    paneTop,
    maxScrollExtent,
  );
}
