# Inline omp images in tmux

MuxPod displays PNG images that omp sends while the terminal is connected. No server helper, disk cache, tmux configuration edits or injected keystrokes. Start omp with `PI_FORCE_IMAGE_PROTOCOL=kitty PI_KITTY_PLACEHOLDERS=1 PI_NO_KITTY_FILES=1 omp` when auto-detection does not select inline Kitty output. A running process must resend images that predate the connection.

## Data path

Keep `capture-pane -ep` as the source of text, scrollback and placement coordinates. A second SSH exec channel on the same transport runs `tmux -C attach-session -E -f ignore-size` with a quoted exact session target. MuxPod only reads from this channel. The tmux `read-only` flag can block `send-keys` from other channels on tmux 3.8. A control client counts as attached in tmux. It must not resize windows or replace the interactive shell. Do not start it for herdr. Close it on session change, disconnect, background suspension and disposal. Scope callbacks to the owning connection and session; never publish stale results. A failed graphics channel must leave text and input working.

Accept only pane-tagged `%output` data for the selected pane. Unescape control-mode octal bytes and parse raw and tmux-wrapped Kitty APC sequences across arbitrary SSH chunks and records. Support direct base64 PNG transmissions, continuations, virtual placements and deletion. Never read a path, shared memory or URL from a graphics command. Discard malformed data and resynchronize at the next command. Bound record and partial transfer buffers, reject PNGs over 8 MiB or 8 megapixels before decoding, and cap decoded pixels at 32 MiB using least-recently-used eviction. Dispose images on eviction and invalidate pending decodes on deletion or owner change. Do not log terminal payloads.

## Display

Map Kitty U+10EEEE cells to image IDs via truecolor foreground and to row and column via combining marks. Use placement dimensions and the same cell metrics as the text. Paint cropped row strips in the virtualized terminal rows without intercepting gestures, changing line height or shifting adjacent text. Reveal only placements present in the current capture. For missing images reserve the cell width without drawing replacement glyphs. Handle both image-first and capture-first arrival. Redraw only affected rows when bytes arrive. Do not change ANSI colors, links, cursor, selection or zoom for ordinary text.

## Limits and verification

Control Mode streams live output, not historical image bytes. No iTerm2, Sixel, local-file transfers or arbitrary cursor-based Kitty graphics in this change. Check fragmentation, pane separation, deletion, invalid input, resource limits, ordering, scrolling, reconnect and disposal in Flutter tests. Compare `capture-pane` with control output on a disposable tmux session. On Waydroid verify a recognizable image from omp's Kitty output, text alignment, scrolling, pane switching and SSH reconnection. Verify that the app still works when the graphics channel is unavailable. Run analyzer and affected tests before building and installing the final APK. Use the physical phone for installation only.
