# Live Kitty images Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox syntax for tracking.

**Goal:** Display live inline omp PNGs through tmux in MuxPod.

**Architecture:** Pair read-only control output with the existing text snapshot. A terminal-scoped store supplies image strips to visible placeholder rows.

**Tech Stack:** Dart, Flutter, dartssh2, tmux.

**Spec:** docs/superpowers/specs/2026-12-25-tmux-kitty-images-design.md

## Global Constraints

No server installation, files, input injection, persistence, payload logs or herdr changes. Direct PNG only, 8 MiB and 8 megapixels per image, 32 MiB decoded cache. Use Waydroid for interaction and the phone for installation only.

## Review Focus

- Split octal escapes or wrapped terminators must assemble once.
- Wrong-pane IDs must not cross sessions.
- Late decodes must not resurrect deletions.
- Offscreen first rows must not shift visible slices.
- EOF during reconnect must not disconnect the terminal.

---

### Task 1: Decode control output

- [ ] `test/services/tmux/kitty_stream_test.dart`: split a wrapped packet at every byte, `expect(images.single.bytes, png)`; reject wrong pane, malformed, oversized and file packets. Run `flutter test --no-pub test/services/tmux/kitty_stream_test.dart` before and after implementation.
- [ ] `lib/services/tmux/kitty_stream.dart`: implement `KittyStream(String pane, void Function(Map<String,String>, Uint8List) emit)` and `void add(List<int> bytes)` with bounded records, octal and APC parsing, continuation assembly, placement and delete events.

### Task 2: Display visible cells

- [ ] `test/screens/terminal/kitty_images_test.dart`: verify row clipping, late decode deletion, both arrival orders, cache limits and adjacent text width. Run `flutter test --no-pub test/screens/terminal/kitty_images_test.dart` before and after.
- [ ] `lib/screens/terminal/widgets/kitty_images.dart`: implement `KittyImages.accept(Map<String,String> fields, Uint8List bytes)` with per-ID invalidation, bounded LRU and native image disposal. Use `ansi_line_row.dart` to replace placeholders with spaces and overlay clipped image strips using cell metrics and Kitty diacritics.

### Task 3: Own the channel and verify

- [ ] `test/screens/terminal/kitty_channel_test.dart`: assert stale output has no effect after switching panes, backgrounding or disconnecting. Verify EOF leaves input available. Run `flutter test --no-pub test/screens/terminal/kitty_channel_test.dart` before and after.
- [ ] `lib/services/ssh/ssh_client.dart`: expose a cancellable `Stream<Uint8List> watchTmuxOutput(String session)` using a dedicated exec session. Bind `KittyStream` and `KittyImages` to the active terminal via `lib/screens/terminal/terminal_screen.dart` and a scoped widget, keyed by client, session and pane. Release subscriptions on suspension and exit.
- [ ] Run `flutter analyze --no-pub` and affected terminal, SSH and tmux tests. Compare raw and captured output, exercise real omp graphics in Waydroid including scrolling, switching and reconnect. Build and install the release APK. Leave changes uncommitted unless requested.
