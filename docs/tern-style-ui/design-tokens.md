# Design tokens — Tern "Geist Glass"

Normative values for MuxPod. Source: Tern v1.0.4
`lib/theme-geist/styles/theme.css` (copied verbatim in `reference/theme.css`),
`app/tern/styles/touch.css`, `phone-layout.css`, `phone-sheet.css`,
`block-pill.css`, and `app/tern/src/view/phone*.rs`.

All new UI code reads these through the token extension (`context.mux`,
sketch below). Raw hex/rgba values are allowed only inside `lib/theme/`.
`design_tokens.dart` is a suggested name; adapt to existing file naming.

## 1. Visual principles

- **Geist Glass, native.** Calm desktop-grade surfaces: warm paper in
  light, near-black in dark; quiet greys; hairlines instead of borders;
  depth from surface lightness, not glows.
- **Colour carries meaning only.** Neutral for 90% of the UI; accent for the
  primary action/focus/live work; status colours only on dots, badges and
  words.
- **One primary action per screen/view.** Everything else default/quiet/danger.
- **Selection is neutral.** Selected rows use ink-alpha plates, never an
  accent fill. Accent focus ring only for keyboard focus.
- **Typography does the work.** Sans UI (Geist); mono only for terminal, code
  and identifiers. Emphasis is a weight step, not a colour.
- **Floating chrome only gets glass/blur.** Cards, content, terminals and
  lists are opaque. No nested glass, no gradients or coloured glows behind
  content.

## 2. Colour tokens

### 2.1 Opaque surface ladder

`--bg-3` is the pane/content surface; `--bg-2` is the page behind it;
`--bg-4/5` are raised cards; `--bg-6` is an opaque floating face.

| Token | Light | Dark | Use |
|---|---|---|---|
| `bg1` | `#EDEDEB` | `#070709` | Sunken fields, search wells, input wells |
| `bg2` | `#EFEFEC` | `#09090B` | Page background |
| `bg3` | `#FBFBFA` | `#0F0F12` | Content/pane/terminal background, top bar |
| `bg4` | `#F6F6F5` | `#17171A` | Cards at rest |
| `bg5` | `#F0F0EF` | `#1D1D20` | Raised cards / secondary sheets |
| `bg6` | `#F5F5F4` | `#232326` | Opaque face of floating bars/sheets/popovers |

### 2.2 Fills and hairlines (ink alpha)

Fills are translucent washes over any surface, **never lines**:
`fill1` 3%, `fill2` 6%, `fill3` 10%, `fill4` 15%.

- Light ink RGB: `24, 26, 44`; dark ink RGB: `255, 255, 255`.
- In Flutter: `ink.withValues(alpha: .03 / .06 / .10 / .15)`; define helper
  fields on the token class so calculations stay in one place.

Hairlines (`--l1…--l4`), **never fills**:

| Token | Light | Dark |
|---|---|---|
| `l1` | `rgba(24,26,44,0.06)` | `rgba(255,255,255,0.07)` |
| `l2` | `rgba(24,26,44,0.09)` | `rgba(255,255,255,0.10)` |
| `l3` | `rgba(24,26,44,0.14)` | `rgba(255,255,255,0.15)` |
| `l4` | `rgba(24,26,44,0.22)` | `rgba(255,255,255,0.24)` |

### 2.3 Text / ink tiers

| Token | Light | Dark | Use |
|---|---|---|---|
| `t1` | `#1B1C20` | `#EDEDED` | Primary text, row labels |
| `t2` | `#55575F` | `#A1A1A1` | Secondary text, icons, values |
| `t3` | `#6A6C74` | `#8A8A92` | Meta, subtitles, section headers |
| `t4` | `#B3B5BB` | `#55555C` | Disabled, faint hints, chevrons |

### 2.4 Accent and semantic tones

Each semantic hue `H` has: `H` (dots, bars, icons, strokes), `H-ink`
(readable text), `H-fill` (solid ground under white ink), `H-tint`/`H-tint-strong`
(soft washes), `H-border` (chip ring), `H-ring` (focus/drop outline).
Start with the base values below; derive tints/rings with alpha on the base
hue (Tern: tint 10% light / 12% dark, tint-strong 16%/20%, border 22%,
ring 55%; `accent-fill-hover` mixes 12% toward black (light) / white (dark),
`press` 20%).

| Token | Light | Dark | Notes |
|---|---|---|---|
| `accent` | `#3D6FFF` | `#5A8CFF` | Focus, links, live/active markers |
| `accentInk` | `#2448C4` | `#9DBCFF` | Accent text (Done, Back, active tab label) |
| `accentFill` | `#2F63F0` | `#2A5FE0` | Solid primary action under white ink (contrast-safe) |
| `live` | `#A86AF4` | `#A86AF4` | Live/agent activity only |
| `liveInk` | `#7540BD` | `#A86AF4` | Live text |
| `ok` | `#2FAE74` | `#3ECF8E` | Healthy/passed/done |
| `okInk` | `#15784B` | `#3ECF8E` | Status text (≥4.5:1) |
| `okFill` | `#167A4D` | `#137348` | Filled success control |
| `warn` | `#D98A0B` | `#F5A524` | Degraded/needs attention soon |
| `warnInk` | `#9A5A00` | `#F5A524` | Status text |
| `warnFill` | `#A15F00` | `#9C5C00` | Filled warning control |
| `bad` | `#E5484D` | `#FF6166` | Error/failed/destructive |
| `badInk` | `#C4262E` | `#FF7B7F` | Error text |
| `badFill` | `#BF3038` | `#B52C35` | Filled destructive control |

Data/chart colours (only if charts/tags are added) are Tern's `--data-0…9`
OKLCH pairs (light 55% L / dark 68% L, chroma 0.10–0.12, hues 255/30/150/75/
305/200/350/110/280/175); see `reference/theme.css` for exact values.

### 2.5 Floating materials, shadows, dim

- **Opaque floats** use `bg6` + 0.5 px `popEdge` + a low-alpha black shadow
  ladder (Tern's `--pop-shadow`/`--modal-shadow` in `reference/theme.css`).
- **Glass** in Tern is a custom GPU `glass()` shader. MuxPod approximates it
  only for floating chrome through `MuxGlass` (`lib/widgets/mux_glass.dart`):
  `BackdropFilter(ImageFilter.blur(...))` with tokens `glassBlurSigma` (24)
  and `glassFill` (`bg6` at 64% light / 60% dark alpha). `MuxSheet` keeps
  the same tint and blur throughout the drag from Medium to Large. Only
  the backdrop blurs, not the sheet contents. `MuxToast` and the key overlay
  HUD use the same glass. The top bar, bottom nav, key row and terminal grid
  stay opaque.
  - Sheet scrim: `sheetScrim` (`t1` at 8% light / black at 30% dark) so the
    glass backdrop stays visible; heavier `modalDim` (~50–55%) is for
    non-sheet loading overlays only.
  - **Fallbacks:** under `MediaQuery.highContrast`, or when positioned in a
    large scrolling area, `MuxGlass` uses opaque `bg6` without a backdrop
    filter. Never nest glass; never blur content surfaces.
- **No decorative shadows or glows on cards/buttons.** Shadow only on
  floating overlays (popover, sheet, palette) and the floating pill.

### 2.6 Terminal colours

Chrome follows the tokens above; the terminal grid keeps MuxPod's
user-selectable terminal schemes (`TerminalColors`, `terminal_colors.dart`).
Update the **default** dark/light scheme only:

| Field | Light | Dark |
|---|---|---|
| background | `bg3` `#FBFBFA` | `bg3` `#0F0F12` |
| foreground | `t1` `#1B1C20` | `t1` `#EDEDED` |
| cursor | `accent` | `accent` |
| selection | `accent` at ~22% | `accent` at ~28% |

ANSI 16 colours stay as the selected terminal theme's values. Never tint the
terminal surface with an opaque card or border.

## 3. Typography

- **UI font:** Geist (weights 400 / 500 / 550; Flutter uses `w400`, `w500`,
  `w600` or variable `FontVariation('wght', 550)` if bundled). The fork
  currently uses `GoogleFonts.spaceGrotesk`; replace it at the point where
  `AppTheme` is rebuilt. `google_fonts: ^6.2.1` is already a dependency —
  use `GoogleFonts.geist` if that method exists in the pinned package;
  otherwise bundle the OFL Geist font under `assets/fonts/` and register it
  in `pubspec.yaml` (keep the OFL license file beside it). Verify offline
  rendering (do not depend on runtime font download).
- **Mono font:** only terminal, code blocks, paths/hashes when explicitly
  marked. Keep the user's terminal font setting; do not change
  `TerminalColors` font handling.
- **No half-pixel sizes.** Sentence case. Titles/rows use
  `letterSpacing: -0.02em` as noted below. Numbers in timers, counts, sizes
  use tabular figures (`FontFeature.tabularFigures()`).
- **Emphasis is a weight step** (500/550), not colour.

### 3.1 Phone / touch ladder (use on phones and touch tablets)

| Role | Size / line | Weight | Use |
|---|---|---|---|
| `pageTitle` | 23 / 27 | 600 | Root tab title, with 16 px leading inset |
| `title` | 17 / 22 | 550 (w600) | Terminal, pushed pages, sheets and compact headers |
| `text` | 17 / 22 | 400 | Row labels, body in touch lists/forms |
| `sub` | 15 / 20 | 400–500 | Secondary rows, buttons, pill labels |
| `meta` | 13 / 18 | 400–500 | Subtitles, section headers, meta, captions |
| `cap` | 12 / 16 | 400–500 | Smallest caption/help; never below 11 |

Letter spacing: `-0.02em` on the 17 px titles and 15–17 px row labels.

### 3.2 Compact (desktop/chrome-scale, used only in dense/desktop surfaces)

| Role | Size / line | Use |
|---|---|---|
| chrome | 13 / 16 | Head row, toolbars, forms |
| meta | 12 / 16 | Meta, column heads |
| copy | 14 / 20 | Reading copy (max ~66ch) |
| cap | 11 / 16 | Captions |

## 4. Sizing and layout tokens

### 4.1 Spacing, radii, controls

| Token | Value | Use |
|---|---|---|
| `gapXs / gapSm / gapMd / gapLg` | 2 / 6 / 10 / 16 px | Gap between siblings (prefer gaps over margins) |
| `pagePad` | 16 px | Screen horizontal padding |
| `cardIn` | 12 px | Sheet/group inner horizontal inset (`--ps-card-in`) |
| `rChip` | 6 px | Chips/keys |
| `rCtl` | 8 px | Touch controls, buttons, fields, tiles |
| `rCard` | 12 px | Cards, non-touch controls (`rCtlDesktop` 6, `rSm` 4) |
| `rPanel` | 16 px | Panels |
| `sheetFloatR` | 20 px | Floating (Medium) sheet corners |
| `sheetLargeR` | 12 px | Top corners of Large sheet |
| `sheetInset` | 8 px | Floating sheet inset from sides/bottom |
| `pillH / pillR` | 56 / 28 px | Floating action pill / compact glass bar |
| `pillClear` | 84 px | Bottom scroll clearance under a pill (`--bp-clear`) |
| `grabber` | 36 × 5 px | Sheet grabber |
| `ctlH` | 44 px | Touch control / row minimum (`--tp-ctl`) |
| `row` / `rowLg` | 44 / 56 px | Standard / two-line touch rows |
| `touchGap` | 12 px | Gap between touch targets |
| `compactCtlH` | 24 / 28 / 32 px | Dense desktop controls (sm / regular / lg) |
| `topBar` | 52 px + top safe inset | Phone top bar (`--ph-top`); 44 px when keyboard is up |
| `keyRow` | 48 px (96 px with second custom row) | Above the software keyboard (`--ek-bar`) |
| `drawerW` | `min(320px, 84vw)` | Future session drawer only |

### 4.2 Elevation / z-order

- Content surfaces: no shadow.
- Floating popover/sheet/palette: 0.5 px edge + layered low-alpha black
  shadow; see `reference/theme.css` `--pop-shadow` / `--modal-shadow`.
- Selected sidebar/nav row may use a lifted neutral plate: `selBg` =
  `#FFFFFF` light / `fill3` dark with an inset hairline + 1 px shadow; never
  accent.

## 5. Motion and haptics

### 5.1 Curves and durations

| Token | Value | Use |
|---|---|---|
| `ease` | `Cubic(0.2, 0.7, 0.2, 1)` | Default state transitions, press fade-out |
| `out` | `Cubic(0.16, 1, 0.3, 1)` | Entrances, pops, sheet rise |
| `spring` | ~500 ms critically damped (bounce 0) | Pills, thumbs, sheet settle, drawer |
| `springSnap` | ~500 ms, small bounce (~0.15) | Toggles, small controls, nav icon swap |
| `leavePop` | 120 ms | Popover/menu exit |
| `leaveModal` | 140 ms | Dialog exit |
| `leaveSheet` | 180 ms | Sheet exit (about half the entrance) |
| Press tint | down 0 ms, fade **300 ms** `out` | Rows, cards, controls |
| Button dip | `scale(0.97)`, ~100 ms down | Compact buttons only |
| Theme switch | instant or one 260 ms window cross-fade | Never per-node transitions |
| Page push | 30% width slide, ~180–250 ms `out` | Sheet internal pages, route push |

Flutter implementation: use `Cubic` constants in `MuxMotion`, `CurvedAnimation`,
and `SpringSimulation`/`AnimationController.unbounded` for sheet/drawer/pill
settles. Tune durations to match the reference recordings; the numbers above
are the Tern contract, not suggestions.

### 5.2 Haptics

| Moment | Flutter |
|---|---|
| Crossing a sheet detent while dragging | `HapticFeedback.selectionClick()` |
| Releasing a page/drawer past commit threshold | `HapticFeedback.lightImpact()` |
| Long-press hold opens a menu / Ctrl locks | `HapticFeedback.mediumImpact()` |
| Typing, keycaps, ordinary taps, scrolling | **no haptic** |

Respect `MediaQuery.disableAnimations` / platform reduce-motion: drop
travel/scale/spring motion, keep fades, cancel rubber-band overshoot.

## 6. Icons

- 16 px design grid, 1.45 px stroke, round caps/joins (Lucide-like). Keep the
  existing icon family (Material icons in the fork) unless a dependency is
  approved; use outlined/rounded variants consistently and never mix filled
  and outlined in the same bar/row.
- Top-bar action icons 19 px; row leading icons 20 px; compact button icons
  16–18 px; active tab/nav 22–24 px.
- Never use emoji as icons; never add decorative gradients/glows; the current
  centre Dashboard FAB gradient/glow is explicitly removed (see
  `components.md` bottom nav).

## 7. Flutter token sketch

Suggested shape (adapt names to the existing `lib/theme/`):

```dart
@immutable
class MuxTokens extends ThemeExtension<MuxTokens> {
  const MuxTokens({
    required this.bg1, required this.bg2, required this.bg3,
    required this.bg4, required this.bg5, required this.bg6,
    required this.t1, required this.t2, required this.t3, required this.t4,
    required this.accent, required this.accentInk, required this.accentFill,
    required this.ok, required this.okInk, required this.warn,
    required this.warnInk, required this.bad, required this.badInk,
    required this.l1, required this.l2, required this.l3, required this.l4,
    required this.ink, required this.brightness,
  });

  final Color bg1, bg2, bg3, bg4, bg5, bg6;
  final Color t1, t2, t3, t4;
  final Color accent, accentInk, accentFill;
  final Color ok, okInk, warn, warnInk, bad, badInk;
  final Color l1, l2, l3, l4;
  final Color ink; // 24,26,44 light / 255,255,255 dark
  final Brightness brightness;

  Color get fill1 => ink.withValues(alpha: 0.03);
  Color get fill2 => ink.withValues(alpha: 0.06);
  Color get fill3 => ink.withValues(alpha: 0.10);
  Color get fill4 => ink.withValues(alpha: 0.15);
  Color get accentTint => accent.withValues(alpha: brightness == Brightness.light ? 0.10 : 0.12);
  Color get accentTintStrong => accent.withValues(alpha: brightness == Brightness.light ? 0.16 : 0.20);
  Color get accentRing => accent.withValues(alpha: 0.55);

  static const light = MuxTokens(
    bg1: Color(0xFFEDEDEB), bg2: Color(0xFFEFEFEC), bg3: Color(0xFFFBFBFA),
    bg4: Color(0xFFF6F6F5), bg5: Color(0xFFF0F0EF), bg6: Color(0xFFF5F5F4),
    t1: Color(0xFF1B1C20), t2: Color(0xFF55575F), t3: Color(0xFF6A6C74), t4: Color(0xFFB3B5BB),
    accent: Color(0xFF3D6FFF), accentInk: Color(0xFF2448C4), accentFill: Color(0xFF2F63F0),
    ok: Color(0xFF2FAE74), okInk: Color(0xFF15784B),
    warn: Color(0xFFD98A0B), warnInk: Color(0xFF9A5A00),
    bad: Color(0xFFE5484D), badInk: Color(0xFFC4262E),
    l1: Color(0x0F181A2C), l2: Color(0x17181A2C), l3: Color(0x24181A2C), l4: Color(0x38181A2C),
    ink: Color(0xFF181A2C), brightness: Brightness.light,
  );

  static const dark = MuxTokens(
    bg1: Color(0xFF070709), bg2: Color(0xFF09090B), bg3: Color(0xFF0F0F12),
    bg4: Color(0xFF17171A), bg5: Color(0xFF1D1D20), bg6: Color(0xFF232326),
    t1: Color(0xFFEDEDED), t2: Color(0xFFA1A1A1), t3: Color(0xFF8A8A92), t4: Color(0xFF55555C),
    accent: Color(0xFF5A8CFF), accentInk: Color(0xFF9DBCFF), accentFill: Color(0xFF2A5FE0),
    ok: Color(0xFF3ECF8E), okInk: Color(0xFF3ECF8E),
    warn: Color(0xFFF5A524), warnInk: Color(0xFFF5A524),
    bad: Color(0xFFFF6166), badInk: Color(0xFFFF7B7F),
    l1: Color(0x12FFFFFF), l2: Color(0x1AFFFFFF), l3: Color(0x26FFFFFF), l4: Color(0x3DFFFFFF),
    ink: Color(0xFFFFFFFF), brightness: Brightness.dark,
  );

  @override MuxTokens copyWith(/* … */) => /* … */;
  @override MuxTokens lerp(ThemeExtension<MuxTokens>? other, double t) => /* … */;
}

extension MuxContext on BuildContext {
  MuxTokens get mux => Theme.of(this).extension<MuxTokens>()!;
}
```

Wire `MuxTokens.light` / `MuxTokens.dark` into `ThemeData.extensions` in
`lib/theme/app_theme.dart` (`AppTheme.dark` / `AppTheme.light`).

### 7.1 ColorScheme mapping (keep Material widgets safe)

Set `useMaterial3: true` but map every role to tokens so stock Material
widgets (progress bars, switches, dialogs, inputs) render in the palette:

- `primary: accent`, `onPrimary: Colors.white`, `primaryContainer: accentTint`,
  `onPrimaryContainer: accentInk`
- `secondary: accent`, `onSecondary: Colors.white`,
  `secondaryContainer: accentTint` — **must stay distinct from `primary`**
  (existing `test/theme/app_theme_test.dart` asserts the indicator/track
  distinction for `LinearProgressIndicator`; keep that intent).
- `surface: bg3`, `onSurface: t1`, `surfaceContainerLowest: bg1`,
  `surfaceContainerLow: bg2`, `surfaceContainer: bg3`,
  `surfaceContainerHigh: bg4`, `surfaceContainerHighest: bg5/6`
- `error: bad`, `onError: Colors.white`, `outline: l2`, `outlineVariant: l1`
- `scaffoldBackgroundColor: bg2`, `canvasColor: bg2`, `dividerColor: l1`
- remove `surfaceTintColor` effects; set component themes' `elevation: 0`
  unless a `MuxSheet`/pill draws its own floating shadow.

### 7.2 Legacy `DesignColors`

`lib/theme/design_colors.dart` currently holds the old cyan palette
(`#00C0D1`) and old greys. During migration:

1. Add the token extension + new `AppTheme` first (Phase 0).
2. Replace screen-by-screen; new code must not import `DesignColors`.
3. Keep a compatibility layer only while old widgets remain: map
   `DesignColors.primary -> accent`, `backgroundDark -> bg2`,
   `surfaceDark -> bg4`, `surfaceLight -> bg3`, `textPrimary -> t1`, etc.,
   or remove fields as the last usages disappear. Do not leave two competing
   palettes at the end of Phase 3.
