# Components and interaction recipes

Normative Flutter component specs for the Tern-style UI. Values come from
`design-tokens.md`; source behaviour from Tern v1.0.4 `phone_sheet.rs`,
`touch.rs`, `phone_actions.rs`, `block_pill.rs`, `extrakeys.rs`,
`styles/phone-sheet.css`, `styles/touch.css`, `styles/block-pill.css`,
`styles/extrakeys.css`. Suggested files live in `lib/widgets/`; adapt names
to the fork without introducing `utils/` or `helpers/`.

## 0. Global interaction rules

- **No Material ink/ripple.** Every tappable surface uses the shared
  `MuxPress` wrapper: a translated-press tint on touch-down that fades out
  over 300 ms (`--out`). Compact buttons additionally dip to `scale(0.97)`
  over ~100 ms on press (`.tp-btn`); rows, cards and anything wider than
  ~240 px get the tint only.
- **Touch targets ≥ 44×44 px**; row heights are 44 or 56.
- Press tint uses `fill2` on the element's own background (or overlays it);
  do not add a background transition on the element that fights the tint.
  Selected rows keep their neutral plate underneath the tint.
- **Haptics** only at the moments listed in `design-tokens.md` §5.2.
- **Semantics**: every icon-only button needs a tooltip/semantic label
  (`Semantics`/`IconButton.tooltip`); rows are buttons when tappable, switches
  expose their checked state.
- **One primary action per view.** A destructive action is never the default
  and always confirms in context.
- **No card-in-card, no side stripes on rounded boxes, no ALL CAPS, no
  decorative gradients/glows, no pixel nudges** (use proper alignment and
  `textHeightBehavior`/baseline rather than 1–2 px offsets).
- **Section headers**: 13/16 weight 500, `t3`; sentence case.
- **Theme switch** changes the whole screen; don't animate every leaf.

`MuxPress` sketch:

```dart
class MuxPress extends StatefulWidget {
  const MuxPress({super.key, required this.child, this.onTap, this.onLongPress,
    this.borderRadius, this.dip = false, this.haptic = false});
  // ...
}

// build:
GestureDetector(
  behavior: HitTestBehavior.opaque,
  onTapDown: (_) => setState(() => _down = true),
  onTapUp: (_) => setState(() => _down = false),
  onTapCancel: () => setState(() => _down = false),
  onTap: widget.onTap,
  onLongPress: widget.onLongPress,
  child: AnimatedContainer(
    duration: _down ? Duration.zero : const Duration(milliseconds: 300),
    curve: MuxMotion.out,
    transform: widget.dip && _down
        ? Matrix4.diagonal3Values(.97, .97, 1)
        : Matrix4.identity(),
    decoration: BoxDecoration(
      color: _down ? context.mux.fill2 : Colors.transparent,
      borderRadius: BorderRadius.circular(widget.borderRadius ?? 8),
    ),
    child: widget.child,
  ),
)
```

Do not use `InkWell`, `ListTile`, `IconButton`, `ElevatedButton`,
`FilledButton`, `Card`, `SnackBar`, or `showModalBottomSheet` unstyled —
build/wrap them with the recipes below and set `splashFactory: NoSplash.splashFactory`
in `ThemeData` as a safety net.

## 1. Top bar (`MuxTopBar`)

Used for every pushed screen and the terminal screen. Phone metrics
(`phone.css`/`phone-layout.css`):

- Height **52 px + top safe inset** (`--ph-top`); **44 px + inset** when the
  software keyboard is up (compact/slim mode: title only).
- Background `bg3`; optional scroll-edge fade: a 16 px gradient below the bar
  (ink 6% light / 35% dark → transparent) fading in as content scrolls under
  it (0–24 px scroll range). Hairline `l1` under the bar only if no fade.
- Layout: leading button 44×44 (menu/back), title column, page tools, trailing
  actions 44×44 with 19 px icons (`t2`, radius 8, pressed `fill2`).
- **Leading button**: when at root — 44 px circular `fill2` button carrying
  the active tab/section icon (Tern's Deck), or a Back button in a child page
  named for the parent (`‹ Changes`): text 17/22 w400 `accentInk`, max 30%
  width, chevron 22 px, wrap to a second clipped line before truncating; tap
  = go up one level; **hold** = menu of all levels + home/drawer.
- **Title block** (min height 44, min width 120, padding 3/8, radius 12,
  tap opens the switcher): first line title 17/22 w550 `t1` +
  optional count badge (`1/2`) 13/18 tabular `t3` + chevron 11 px `t3`;
  second line subtitle 13/16 `t3` (directory/command, or page context);
  both ellipsize; never overlay title and actions.
- **Page tools** (optional): up to 2 inline 44 px actions for the current
  page, then the global actions. On the terminal: Find, bell/inbox badge
  (if alerts exist for the connection), `⋯` (pane & tab actions), `+`
  (new window/pane) — only actions MuxPod actually supports.
- **Root tabs:** use `pageTitle` and a circular `fill2` surface for the
  last action. At larger text sizes, drop the subtitle when both lines
  no longer fit. Keep the title and actions accessible.
- **Slim mode:** when `MediaQuery.viewInsetsOf(context).bottom > 0` or window
  height < 520 px, render the 44 px bar with title (and leading Back if
  pushed); hide subtitle, page tools and global actions.
- **Never** put a Material `AppBar` with default elevation/surfaceTint. Use a
  custom `PreferredSizeWidget`/`Stack`/`Column` or a `MuxTopBar` inside a
  `Scaffold` with `extendBodyBehindAppBar`.

## 2. Bottom navigation (MuxPod adaptation)

MuxPod keeps 5 equal tabs: Servers, Keys, Dashboard, Alerts, Settings.
Replace the current 72 px bar with the floating 72 px gradient/glow circle
(`home_screen.dart` `_buildCenterButton`) — that style is forbidden.

- Container: height **56 px + bottom safe inset** (or 64 px max), opaque
  `bg2` with a 1 px `l1` top hairline. No shadow, no blur, no rounded floating
  pill, no notch.
- 5 equal items; each has a 44×44+ hit area, icon 22–24 px and a 12/16 w500
  label. Fit long labels to the tab width rather than showing an ellipsis.
- Inactive: `t3`; active: `accentInk` + w600 label (no filled pill behind
  it, no gradient; an optional 3 px neutral/accent dot is not needed).
- Keep `currentTabProvider` indices (0 Servers, 1 Keys, 2 Dashboard,
  3 Alerts, 4 Settings) and existing screen state in `IndexedStack`.
- The Dashboard tab is a normal tab item; do not keep a raised centre button.
- Tablet/foldable: same bar is acceptable; if a rail is added later, use the
  same tokens and 44 px rows.

## 3. Rows, sections and groups

Tern list anatomy (`phone-sheet.css` `.ps-section/.ps-group/.ps-row`):

- **Section header:** 13/16 w500 `t3`, margin 22 px top, 8 px bottom,
  16 px left (aligned to row label start if no icon), ellipsis.
- **Group:** flat; rows span the full width; no card background. A separating
  full-width `l1` hairline between groups; rows inside a group have an inset
  hairline starting at the label (12 px inset + 50 px).
- **Row height:** 44 px standard, 56 px for two-line/prominent rows (`.lg`).
- **Row padding:** 0 24 px 0 28 px (card inset 12 + 16 left, 12 + 14 right);
  gap 14; leading icon 20 px `t2`; label 17/22 w400 `t1` (ellipsis);
  optional value 17/22 `t3`/`t2`; trailing chevron 16 px `t4`; optional
  switch/stepper.
- Destructive row label/icon `bad`; disabled `t4`; pressed `fill2`
  immediately, fading 300 ms (no scale on rows).
- Optional two-line rows: title 17/22 `t1`, sub 13/18 `t3`.
- Selection inside lists/trees: neutral plate (`fill3` or `selBg` with inset
  hairline + subtle lift), never accent tint; keyboard focus may use
  `accentRing` inset only for keyboard navigation.
- Use `ListView`/`CustomScrollView` + a slim row widget rather than
  `ListTile` (default 56 px min, 16 px padding, Material splash, theme tints
  are all wrong). Suggested API:

```dart
MuxSection(
  title: l10n.serversSectionActive,
  children: [
    MuxRow(
      leading: Icon(Icons.dns_rounded, size: 20),
      title: connection.name,
      subtitle: connection.host,
      trailing: MuxStatusDot(tone: .ok),
      onTap: ...,
    ),
  ],
)
```

## 4. Buttons and actions

Flat chip look, no rim/shadow/capsule except the primary pill:

| Variant | Rest | Pressed | Text | Size |
|---|---|---|---|---|
| default | `fill2` | `fill3` | `t1` 14/20 w500 | min-h 32 (touch bar) / 44 pill |
| quiet | transparent | `fill2` | `t2` or `accentInk` | 44 hit area, text 17/22 or 15/20 |
| primary — sheet foot | `accentFill` | `accentFillHover` | white 16/20 w600 | 50 px tall, **radius 8**, full width in the sheet foot (Tern `.ps-primary`) |
| primary — floating pill | `accentFill` | `accentFillHover` | white 15/20 w600 | **44 px tall, radius 22**, solid capsule inside `MuxActionPill` only |
| danger | transparent | `fill2` | `bad` | same as default/row |

- Radius: 8 for rectangular chips, 22–28 for pills; no glow/gradient.
- Busy: keep width, replace label with small spinner (16 px) and disable
  repeat taps. Disabled: `t4` / 40% opacity, with a reason when not obvious.
- Labels are verbs in sentence case (`Open`, `Restart`, `Close tab`), not OK.
- **One** primary action visible per view/sheet; sheet foot uses a single
  full-width **50 px `accentFill` button with radius 8** (Tern `.ps-primary`),
  white 16/20 w600, above the safe area with a fade under it. **Do not draw
  the sheet-foot primary as a capsule**: the 44 px / radius 22 solid capsule
  is only the primary inside the floating `MuxActionPill` (§10).

## 5. Bottom sheet (`MuxSheet`)

The one overlay used across the app. Do not call `showModalBottomSheet` with
defaults; if it is used as the route host, set `backgroundColor:
Colors.transparent`, `elevation: 0`, `isScrollControlled: true`,
`enableDrag: false`, `barrierColor: Colors.transparent` and draw scrim/sheet
yourself. Prefer a custom route/overlay with `PopupRoute` or
`Navigator.push` + transparent page.

### Geometry and detents (from `phone_sheet.rs` / `phone-sheet.css`)

- **Scrim:** full-screen Tern sheet scrim (`sheetScrim`: `t1` at 8% light /
  black at 30% dark) so the Medium glass backdrop stays visible; tap closes;
  ignore taps during exit.
- **Detents:**
  - **Medium:** height = 55% of window, minimum 300 px; floating: inset 8 px
    from left/right/bottom, radius **20 px**, modal glass/`bg6` translucent
    with shadow. If content is shorter than Medium, float at content height
    as the single detent (menu style). Medium exists only when Large is at
    least 48 px taller than Medium.
  - **Large:** just under the top bar (`topBar + 6 px`), edge-to-edge,
    top corners **12 px**, same glass and blur as Medium. Body scrolls
    inside Large; at Medium the body does not scroll and dragging it up grows
    the sheet.
- **Grabber:** 36×5 px, radius 3, `t4`, 7 px top padding inside an 18 px grab
  zone; drag handle area includes header.
- **Header:** min height 52 px, padding 0 12 px 8; three-column grid so the
  title stays centered between Cancel/Done (or left-aligned share style when
  a 44 px leading icon tile is present: icon tile 44×44, radius 22, `fill1`
  + hairline `l1`).
  - Title 17/22 w550 `t1`; optional sub 13/16 `t3`; ellipsis.
  - Done: 17/22 w600 `accentInk`, 44 px tall, right; Cancel: 17/22 `t2`,
    left; Back: accent with chevron and parent name, max width.
  - Press: opacity .5 immediately, no dip.
- **Body:** `bg6` (or glass face); 12 px horizontal card inset; section
  headers; groups; tiles; steppers; bottom padding = foot height + 12 px.
  No scrollbar shown; overscroll contained.
- **Quick tiles (`.ps-tiles`):** 4-column grid, gap 8, margin 12 px,
  each 76 px tall, **no tile background** (icon over label; plate `fill2`
  only while pressed): icon 20 px `t2`, label 13/16 w550 `t1`, optional meta
  11/14 `t3`; disabled `t4`.
- **Stepper:** bare `− value +`: buttons 44×36, icon 16 `t2`, value 14/36
  tabular `t2`, disabled `t4`.
- **Search row** (pane sheet): 44 px tall, margin 12, radius 8, `bg1`,
  inset hairline `l1`, icon 17 `t3`, placeholder 15/20 `t3`; focused ring
  inset `accentRing`.
- **Foot:** pinned; padding 12 top + safe bottom + 12; one 50 px `accentFill`
  primary pill with radius 8; gradient from transparent to `bg6` over 12 px
  so scrolling text never sits under the button.
- **Undo toast:** 10 px gap above the key row/composer; see §12.

### Drag physics and transitions

- Touch on grabber/header (or body at Medium, or body top at Large): track
  pointer 1:1; crossing a detent triggers `selectionClick` haptic; past the
  top detent apply rubber-band resistance.
- Release: project velocity to a detent (spring settle, ~500 ms critically
  damped; Tern `--ph-spring: spring(500ms, 0)`); if dragged > 30% of sheet
  height below the lowest detent or flicked down faster than 1000 px/s,
  close; otherwise return.
- Entrance/exit: rise with `out`/spring (~500 ms); exit ~250 ms and about
  half the entrance.
- Corners/inset morph between Medium (inset 8 / radius 20 / floating glass)
  and Large (inset 0 / radius 12) with drag progress; clip
  overhang at the screen foot.
- **Pushed pages:** header shows Back naming the parent; new page slides in
  from 30% of width (`out`, 180–250 ms); Esc/Android back pops one page
  before closing the sheet; title/content crossfades.
- **Keyboard:** `MediaQuery.viewInsets.bottom` grows the sheet and reveals
  the focused field above the pinned foot; content stays scrollable.
- **Accessibility:** `role=dialog`, trap focus inside, restore focus on close;
  drag handle has an accessible label; buttons/rows have semantics.

Suggested Flutter surface: a `MuxSheetController`/`showMuxSheet(...)`
returning `Future<T?>`, with a `MuxSheet` widget implementing the drag
gesture and `AnimatedBuilder`/`SpringSimulation`; internal pages can be a
`Navigator` or a simple stack inside the sheet (`MuxSheetPage`).

## 6. Search field

- Height 44 (touch) / 36 compact; radius 8; `bg1` well; inset hairline `l1`;
  focus ring inset `accentRing` (no glow/outline).
- Leading search icon 17 px `t3`; text 15/20 `t1`; placeholder `t3`;
  trailing clear button 44×44 (`t3`); no default Material filled field.
- Used in sheets as a button row (`ps-search`, tap opens the palette/search
  page) or as an editable field inline.

## 7. Segmented control, tabs, filters

- **Segmented:** outlined group, radius 8, hairline `l1`; chosen segment uses
  a flat neutral plate (`fill3` or `selBg`), not a raised thumb, not accent
  fill; labels 13/16 w500, inactive `t3`, active `t1`.
- **Underline tabs:** 13/16, inactive `t3`, active `t1` + 2 px accent
  underline (only for content tabs, not for filters); count label `t3`.
- **Filter chips:** height 32, radius 8, `fill2`; selected `rowCur`/`fill3`
  with `t1`; never accent-filled.
- **Menu/popover:** radius 12, opaque `bg6` (or glass) + floating shadow;
  rows min-height 24 compact / 44 touch, inset 5–8; selected row neutral
  plate; destructive `bad`; keyboard/type-ahead for desktop; exit 120 ms.

## 8. Status dot, badge, tags

- **Status dot:** 6×6 px circle, semantic hue (`ok`/`warn`/`bad`/`live`/
  `accent`/`t4` muted). Colour the dot or the word, never the row.
- **Badge:** height 18–22, radius 6, padding 0 6, 13/18 w500; tinted
  background (`H-tint`) + `H-ink` text or outline `H-border`; destructive
  same with `bad`. Counts use tabular figures.
- **Text tones:** use `design-tokens.md` semantic ink colours; no standalone
  `.ok/.error` colour classes with hex values.

## 9. Key row (`MuxKeyRow`) — above the software keyboard

Replaces the current `SpecialKeysBar` visuals (keep the custom-keys feature).

- Sits directly above the keyboard (or at the window foot when the keyboard
  is hidden on tablets), height **48 px**; **96 px** when the optional custom
  keys row is shown. Caps are horizontally scrollable; pane content stops
  above it (`--ek-bar`).
- **Default caps:** `esc tab ctrl alt ← ↓ ↑ → Paste Enter`
  (in MuxPod add existing keys only if supported). Extra keys row shows the
  user's custom chords (`⌃B %` style labels; on touch keep plain key names).
- **Caps:** min 44×40–44 hit area, gap 6, radius 8, `fill2` background when
  resting on the bar; press tint `fill3` immediately fading 300 ms; **no
  dip**, **no haptic** while typing; labels 13/16 w500 `t1`.
- **Ctrl latch:** tap latches `ctrl` for the next key. While latched, caps
  cross-fade (not slide) to the chords they make, named: `^C stop`,
  `^D eof`, `^R search`, `^L clear`, `^Z suspend`, `^A start`, `^E end`
  (adapt to actions that exist); tapping a chord sends it; typing a letter
  sends it with Ctrl; either releases the latch. Double-tap locks Ctrl
  (lock glyph) until tapped again. Haptic: `selectionClick` on latch,
  `mediumImpact` on lock.
- **Alt latch:** same one-shot behavior without its own chord layer.
- **Arrow gestures:** swipe up on `← ↓ ↑ →` sends the page key as Termux
  does: Home, Page Down, Page Up, End (small corner hint); with ctrl/alt held
  it sends that modifier + key. At a shell prompt, holding `↑` **400 ms**
  opens History (corner clock hint); hidden in full-screen programs/chats
  without history.
- **Paste / Enter:** paste button uses the existing paste flow; Enter sends
  carriage return.
- **Keyboard handling:** use `MediaQuery.viewInsets` + `AnimatedPadding`/
  `resizeToAvoidBottomInset` so the row rides the keyboard and pane retains
  focus. Keep the keyboard up when tapping key caps (`GestureDetector` must
  not steal focus from the terminal input).
- Tern's terminal-screen composer/input (if MuxPod keeps an input sheet or
  dialog) uses the same glass pill style; do not add a permanent text field
  row if it conflicts with terminal touch selection.

## 10. Floating action pill (`MuxActionPill`)

For block/tool screens where there is a primary action (file browser, custom
keys editor, future content blocks) — not on the plain terminal unless a
specific task says so.

- Container: floating at the bottom, inset `min(38, safeBottom + 8)` px from
  sides/bottom (`--ph-island`), height **56 px**, radius **28**, glass/`bg6`
  face + floating shadow + 0.5 px edge; content scrolls **under** it and pads
  its foot by **84 px** (`--bp-clear`). Hide when a sheet covers the block.
- Up to **3 quiet actions** (44 px tall, min-width 44, padding 0 12, icon 18,
  label 15/20 w500 `t2`) followed by **one white-ink primary pill**
  (`accentFill`, 44 px tall, radius 22, 15/20 w600). Overflow goes to the
  `⋯` sheet, long-press menus and swipe actions.
- **Change capsule:** while unsaved edits exist, a second capsule buds out
  above the pill (8 px gap, min height 52, radius 26): summary text 15/20
  w500 `t1`, optional note 13/18 `t3`, Undo/Revert quiet button and commit
  primary pill (Save/Write); error state uses `bad` on the message/icon.
- No haptic on pill press; the resulting action's outcome may confirm.

## 11. Toast

- Bottom-center/width-constrained, above the key row/composer (10 px gap)
  or above the bottom nav; opaque `bg6` or light glass; radius 12; padding
  10–12 × 14; icon 16 (check `ok`, alert `warn`/`bad`) + message 13/18 `t1`;
  optional single text action (`Undo`, accent ink); auto-dismiss ~4 s;
  slide/fade in with `out`, fade out 120–180 ms.
- Do not use default `SnackBar` styling; if using `ScaffoldMessenger`, wrap
  the content in a token-styled container with `behavior: floating`,
  `backgroundColor: bg6`, `elevation: 0`, margin/inset matching.

## 12. Loading, empty, error, success states

Every view/screen defines all four:

- **Loading:** skeleton shapes matching the arriving content (rows/card
  shapes, subtle shimmer or static `fill2`); no bare centred spinner with
  “Loading…”. Long operations may add a small 16 px spinner + label in the
  action/row.
- **Empty:** calm icon or none, title 17/22, one line 13/18 `t3`, and the
  one action that fixes it (button in the head or primary pill); no empty
  bordered box.
- **Error:** inline card or sheet with icon `bad`, message `t1` 15/20, cause
  optional 13/18 `t3`, one Retry/Reconnect action; destructive confirmation
  names the target and consequence.
- **Success:** settle into the final state; optional toast for actions.

## 13. Forms and pickers

- Field: label above 13/16 w500 `t2` (or inline row for settings), input
  well `bg1`/transparent with inset `l1`, focus ring inset `accentRing`, no
  outer glow; height 44 touch / 36 compact; radius 8; text 15/20–17/22 `t1`;
  helper/error 13/18 (`t3` / `badInk`).
- Switches: iOS-style 51×31 track/knob with `accentFill` on, neutral track
  off, generous hit area; use `CupertinoSwitch` or a custom `MuxSwitch` with
  token colours (do not leave Material switch defaults).
- Pickers: single-choice/date/sort use a `MuxSheet` at Medium with a group
  of 44 px rows, checkmark/trailing dot on the selected row, no separate
  confirm button when selection applies immediately; multi-field forms use a
  pushed sheet page with one primary foot button (`Save`).
- Destructive confirm: sheet or inline confirm strip naming the object and
  consequence; destructive button is `badFill`/`bad`, never the default;
  cancel is quiet.

## 14. Accessibility and performance checklist

- All tappables ≥44 px; semantics labels on icon buttons; rows announce
  title/sub/value/state; switches expose checked; sheets trap focus and
  restore it.
- Contrast: body text ≥4.5:1 on its surface; use `*-ink` tokens for text,
  base hue for dots/marks (≥3:1). Both light and dark must pass.
- Avoid rebuilding the whole 9 000-line terminal screen on key presses:
  extract chrome widgets, use `ValueListenableBuilder`/`select`/const
  widgets, keep polling updates isolated (the existing `_TerminalViewData`
  pattern is there for this reason).
- Blur/glass: limit to one `BackdropFilter` layer, never over scrolling
  lists/terminal, always have opaque fallback; check frame timing on a
  mid-range Android device.
