# MuxPod migration map and agent task briefs

This is the execution plan for refactoring `labi-le/mux-pod` to the design
system described in `README.md`, `design-tokens.md`, `components.md` and
`phone-shell.md`.

## 0. Repository snapshot and guardrails

- Fork: `github.com/labi-le/mux-pod`, branch `main`, snapshot `c33d0fd`
  (“feat: General file upload — transfer any file from device to remote
  (#106)”). The fork is **older than upstream** `moezakura/mux-pod` main; do
  not copy files from upstream blindly — paths below refer to this fork.
  Verify with `git rev-parse --short HEAD` and `rg --files lib` before editing.
- Stack: Flutter 3.24+ / Dart 3.10, Riverpod 3, dartssh2, google_fonts,
  flutter_secure_storage, shared_preferences. Backends: tmux and herdr.
- **Preserve all behaviour**: SSH, tmux/herdr command building, polling
  (`adaptive_polling.dart`, ~100 ms), ANSI parsing/rendering, providers,
  storage, deep links, notifications, custom key execution, licensing.
- **Do not touch**: `lib/services/**`, `lib/providers/**` (except UI-only
  additions when unavoidable — prefer none), `lib/main.dart` logic,
  `android/**`, `ios/**`, `analysis_options.yaml`, `pubspec.lock` (unless
  adding fonts requires asset registration), generated `lib/l10n/app_localizations*.dart`
  (edit the `.arb` files and let `flutter gen-l10n` regenerate).
- **No new packages** unless a phase task explicitly asks (none required:
  use Flutter SDK + existing deps). No `utils/`/`helpers/`/`common/` folders
  (constitution). Keep existing doc comments; write new comments only where
  the codebase style needs them.
- **l10n:** every new string goes into `lib/l10n/app_en.arb` and
  `lib/l10n/app_ja.arb` with the same key; access via `context.l10n.*`.
- **Tests:** `make analyze`; CI parity is
  `flutter test --exclude-tags=repro` (`.github/workflows/ci.yml`). `make test`
  runs plain `flutter test`; `test/repro/` suites are tagged `repro` in
  `dart_test.yaml` and assume a local sshd at `127.0.0.1:22`, so never chase
  their failures without sshd — use the CI-parity command and name the
  exclusion. Live-sshd suites needing Docker may be excluded with
  `--exclude-tags=live-sshd` and noted in the PR. `make build-apk` fails at
  signing without `android/app/upload-keystore.jks` — expected, not a code
  failure.
- **Existing tests are acceptance criteria:** update tests alongside the
  visual change instead of deleting them:
  `test/theme/app_theme_test.dart` (keep its distinct-progress-track intent),
  `test/screens/terminal/*_test.dart`, `test/widgets/*`, and the relevant
  `test/screens/**` tests for touched tabs/forms. Behaviour assertions stay.

## 1. Current UI inventory (fork snapshot)

| Area | Current files | State / problem |
|---|---|---|
| Theme | `lib/theme/app_theme.dart` (501), `design_colors.dart` (76), `terminal_colors.dart` (130) | Space Grotesk + Material 3; old cyan (`#00C0D1`) and grey palette; 40 px/20 px MD3 radii in old docs; many Material component themes with defaults |
| App shell | `lib/screens/home_screen.dart` (814) | 5-tab bottom nav with 72 px bar, raised 72 px gradient/glow Dashboard circle (`_buildCenterButton`) — remove the glow; keep indices/provider |
| Terminal | `lib/screens/terminal/terminal_screen.dart` (9032), `widgets/ansi_text_view.dart`, `widgets/terminal_zoom.dart` | Monolithic screen; Material AppBar/dialogs/bottom sheets; breadcrumb + pane selector exist; polling via ValueNotifier |
| Special keys | `lib/widgets/special_keys_bar.dart` (1567), `custom_key_button_widget.dart`, `key_overlay_widget.dart` | Material chips/buttons; needs shared key row visuals, latches, arrow gestures, custom keys row |
| Dialogs/pickers | `lib/widgets/dialogs/*` (10 files), `lib/screens/settings/pickers/*` (12 files) | Material `AlertDialog`/`showModalBottomSheet`/pickers; inconsistent radii/colours |
| Screens | `dashboard/` (503), `connections/` (1702 + form + tile), `keys/` (3 screens), `notifications/notification_panes_screen.dart`, `custom_keys/`, `file_browser/` | Mixed cards, Material components, old palette; settings already reorganized into categories + search + master/detail (keep logic) |
| Settings | `lib/screens/settings/**` | Category list/detail, search, sections, pickers; behaviour is good, styling is Material-heavy |
| Tests | `test/theme/app_theme_test.dart`, `test/screens/**`, `test/widgets/**`, `test/providers/**` | `app_theme_test.dart` asserts `scheme.secondary == DesignColors.primary` and `secondaryContainer != primary`; update only when palette changes intentionally |

## 2. Target structure

New shared UI code (descriptive names, no `utils/`):

```text
lib/theme/
  mux_tokens.dart          # MuxTokens ThemeExtension + light/dark + MuxMotion/MuxSpacing
  app_theme.dart           # ThemeData built from tokens; compatibility themes removed by Phase 4
  design_colors.dart       # temporary compatibility mapping, deleted or trimmed by Phase 4
  terminal_colors.dart     # keep user schemes; update default dark/light only
lib/widgets/
  mux_press.dart           # tint/dip press feedback, no ripple
  mux_top_bar.dart         # 52/44 px top bar
  mux_bottom_nav.dart      # flat 5-tab bar
  mux_row.dart / mux_section.dart
  mux_button.dart          # variants + primary pill
  mux_sheet.dart           # Medium/Large two-detent sheet, drag physics, push pages
  mux_switch.dart / mux_text_field.dart
  mux_key_row.dart         # replaces special_keys_bar visuals, keeps custom keys
  mux_action_pill.dart     # 56 px floating pill + change capsule
  mux_toast.dart           # styled toast helper
  mux_states.dart          # empty/loading/error/skeleton helpers
lib/screens/terminal/
  terminal_screen.dart     # keep logic; extract chrome to widgets/sheets
  widgets/terminal_actions_sheet.dart
  widgets/pane_switcher_sheet.dart
  widgets/terminal_top_bar.dart (or reuse mux_top_bar)
```

Keep new widgets small and testable; each phase adds widget tests for its new
primitives (press feedback, row layout/tap target, sheet detents/dismiss,
key latch state). Do not write tests that assert raw colours where a semantic
token lookup is available.

## 3. Phases

Each phase is a separate branch/PR from `main`. Do not start Phase N+1
before Phase N is merged or explicitly approved; phases have shared
contracts (`MuxTokens`, `MuxSheet`, row APIs).

### Phase 0 — Token foundation and press primitive (prerequisite)

**Goal:** replace the legacy palette/theme with `MuxTokens` and make the
whole app use the shared design tokens before touching screens.

**Files:**
- add `lib/theme/mux_tokens.dart` (or `design_tokens.dart`), `lib/widgets/mux_press.dart`
- edit `lib/theme/app_theme.dart`, `lib/theme/design_colors.dart` (compat mapping),
  `lib/theme/terminal_colors.dart` (default themes only)
- edit `test/theme/app_theme_test.dart`, add `test/theme/mux_tokens_test.dart`

**Tasks:**
1. Implement exact light/dark tokens from `design-tokens.md` §2–§4
   (`MuxTokens extends ThemeExtension<MuxTokens>`, `context.mux`), helper
   fill/tint getters, radii, spacing, motion constants (`mux_tokens.dart` or
   separate `mux_motion.dart`). Include `copyWith`/`lerp` so theme switching
   is safe.
2. Rewrite `AppTheme.dark` / `AppTheme.light` to build `ThemeData` from
   tokens: colorScheme mapping (§7.1), `scaffoldBackgroundColor: bg2`,
   `dividerColor: l1`, `splashFactory: NoSplash.splashFactory`, component
   themes with zero elevation/surfaceTint, no Space Grotesk
   (`GoogleFonts.geist` if available in pinned google_fonts; otherwise bundle
   OFL Geist under `assets/fonts/` and register it; verify offline rendering;
   keep terminal mono fonts untouched).
3. Map `DesignColors` fields to the new tokens (so untouched screens switch
   palette without code edits): `primary -> accent`, `backgroundDark -> bg2`,
   `surfaceDark -> bg4`, `canvasDark -> bg2`, `inputDark -> bg1`,
   `borderDark -> l2`, `textPrimary -> t1`, `textSecondary -> t2`,
   `textMuted -> t3`, `success -> ok`, `error -> bad`, `warning -> warn`,
   and the light equivalents (`surfaceLight -> bg3`, `backgroundLight -> bg2`,
   `textPrimaryLight -> t1 light`, etc.). Keep `DesignColors` names until
   Phase 4; new code must not import it.
4. Update default dark/light `TerminalTheme` in `terminal_colors.dart` to the
   token mapping in `design-tokens.md` §2.6. Keep all selectable schemes and
   custom terminal font behaviour.
5. Implement `MuxPress` (tint `fill2` on down, 300 ms fade out, optional
   `.97` dip for compact buttons, optional haptic for long-press). Do not
   rely on `InkWell`.
6. Update `test/theme/app_theme_test.dart`: keep its intent (progress
   indicator track must be distinguishable from indicator); assert against
   new tokens (`secondaryContainer != primary`, etc.). Add tests: token
   light/dark values, `fillN` alphas, `MuxTokens.lerp`/lookup via
   `Theme.of(context).extension<MuxTokens>()`, `MuxPress` press tint/dip
   behavior.

**Acceptance:** app compiles/analyzes; existing screens still run with the
new palette via `DesignColors` mapping; no screen code changed except
imports if strictly needed; tests pass.

---

### Phase 1 — App shell, bottom navigation, top-level tabs

**Goal:** the five tabs and pushed list/detail screens use the same components.

**Files:**
- add `lib/widgets/mux_top_bar.dart`, `mux_bottom_nav.dart`,
  `mux_row.dart` (with `MuxSection`/row helpers), `mux_button.dart`,
  `mux_badge.dart`
- edit `lib/screens/home_screen.dart`
- edit `lib/screens/dashboard/dashboard_screen.dart`
- edit `lib/screens/connections/connections_screen.dart`,
  `lib/screens/connections/widgets/connection_tile.dart`
- edit `lib/screens/keys/keys_screen.dart`
- edit `lib/screens/notifications/notification_panes_screen.dart`
- edit `lib/screens/settings/settings_screen.dart`,
  `lib/screens/settings/category_list_view.dart`,
  `lib/screens/settings/category_detail_screen.dart`,
  `lib/screens/settings/widgets/settings_*`
- update relevant widget tests in `test/screens/**`, `test/widget_test.dart`

**Tasks:**
1. `MuxBottomNav`: flat 56 px + safe area bar, `bg2`, 1 px `l1` top
   hairline, 5 equal items (22–24 px outlined/rounded icons, 11/14 labels),
   active `accentInk` + w600, inactive `t3`. **Delete** the 72 px centre
   gradient/glow circle and its shadow; Dashboard becomes a normal tab.
   Keep `currentTabProvider` indices and `IndexedStack`.
2. Shared `MuxTopBar` (`components.md` §1): 52 px + safe top, title 17/22 +
   subtitle 13/16, 44 px actions, optional Back. Use it for top-level tab
   headers and pushed screens; remove Material `AppBar` styling.
3. `MuxSection`/`MuxRow` (`components.md` §3): 44/56 px rows, 20 px leading
   icons, label/value/chevron, inset hairline, press tint; no `ListTile`,
   no wrapped `Card`.
4. Restyle each tab per `phone-shell.md` §10:
   - Dashboard: header + optional meta, recent sessions as rows with server
     icon/name/relative time/status dot; empty state.
   - Servers: grouped section per connection (header row with name/host/
     status dot; expandable session rows); no heavy connection cards;
     preserve expand/collapse, attach, new session, all existing actions
     (move overflow to `⋯`/sheet where needed).
   - Alerts: header + filter segmented; grouped alert rows with semantic dot
     and meta; keep jump/clear logic; empty state.
   - Keys: grouped key rows; primary Generate action in top bar/primary
     button; preserve secure-storage flows.
   - Settings: keep categories/search/master-detail behaviour; restyle
     rows/sections/search field/switches; pickers are migrated in Phase 2.
5. All strings via `context.l10n`; add missing en/ja entries; sentence case.
6. Add widget tests for bottom nav, row tap target ≥44, section headers,
   row press feedback (via `MuxPress`).

**Acceptance:** all 5 tabs restyled in light/dark; no gradient/glow FAB; no
Material `Card`/`ListTile` left in these screens; existing navigation and
provider tests pass; screenshots at 390×844 attached.

---

### Phase 2 — Sheets, dialogs, forms and pickers

**Goal:** replace Material modal chrome app-wide with `MuxSheet`/token-styled
fields and switches.

**Files:**
- add `lib/widgets/mux_sheet.dart`, `mux_switch.dart`, `mux_text_field.dart`,
  `mux_toast.dart`
- migrate `lib/widgets/dialogs/*` (pane chooser, new/rename window, resize,
  font pickers, theme, custom key editor, overwrite confirm)
- migrate `lib/screens/settings/pickers/*`, `lib/screens/settings/search/*`
  (search field)
- migrate `lib/screens/connections/connection_form_screen.dart`
- migrate `lib/screens/keys/key_generate_screen.dart`,
  `key_import_screen.dart`, `lib/screens/custom_keys/custom_keys_screen.dart`
- update tests under `test/widgets/**`, `test/screens/**`

**Tasks:**
1. Implement `MuxSheet` per `components.md` §5: scrim, grabber 36×5,
   Medium (55% min 300, inset 8, radius 20, glass/opaque) / Large
   (edge-to-edge below top bar, top radius 12), 1:1 drag with rubber-band,
   spring settle, 30% / 1000 px/s dismiss, pushed pages (Back, 30% slide),
   keyboard refit, focus trap, sections/groups/tiles/stepper/foot primary.
   If a menu is shorter than Medium, float at content height with a single
   detent.
2. Implement `MuxTextField` (bg1 well, inset l1, inset accentRing on focus,
   no glow), `MuxSwitch` (iOS-style 51×31, accentFill on, neutral off),
   `MuxConfirm`/confirm strip (contextual destructive confirmation, verb
   labels, one danger action).
3. Migrate dialogs in priority order: pane chooser, new/rename window,
   resize → `MuxSheet` at Medium/Large; overwrite/delete confirms → confirm
   strip/sheet; font/theme pickers → picker sheet with neutral selected row
   and immediate apply; connection form → Tern form fields/groups (keep all
   validation, SSH test, save logic identical); keys generate/import →
   pushed pages or sheet pages with one primary foot action; custom keys
   editor → grouped rows + sheet editor.
4. Replace default `showModalBottomSheet`/`AlertDialog`/`SnackBar` chrome in
   touched code with the new widgets. Keep route/return contracts and
   provider calls identical. Do not change dialog results or validation
   messages except formatting/l10n.
5. Tests: sheet detent snapping/dismiss, drag threshold, push/back, keyboard
   inset; form field focus ring; picker selection; existing dialog tests
   updated only for widget structure/visuals while preserving behaviour
   assertions.

**Acceptance:** no default Material modal chrome remains in touched flows;
all form logic/tests pass; sheets behave at 390×844 and 390×420 keyboard;
screenshots light/dark attached.

---

### Phase 3 — Terminal screen phone shell

**Goal:** use the compact layout on the terminal screen.

**Files:**
- edit `lib/screens/terminal/terminal_screen.dart` (extract chrome; do not
  rewrite polling/SSH/state logic)
- add `lib/screens/terminal/widgets/terminal_actions_sheet.dart`,
  `pane_switcher_sheet.dart` (reuse `mux_sheet.dart`, the existing
  `_PaneLayoutVisualizer`/`_PaneLayoutPainter` in `terminal_screen.dart`
  extracted to a shared widget, and `lib/widgets/dialogs/pane_chooser_dialog.dart`)
- replace `lib/widgets/special_keys_bar.dart` visuals with
  `lib/widgets/mux_key_row.dart` (keep custom keys provider/execution and
  public call sites stable; update `custom_key_button_widget.dart` styling)
- adjust `lib/screens/terminal/widgets/ansi_text_view.dart` background/
  selection/cursor colours to token defaults only if needed (do not alter
  ANSI parsing/rendering)
- update terminal tests in `test/screens/terminal/**`, `test/widgets/**`

**Tasks (details in `phone-shell.md`):**
1. `MuxTopBar` on terminal: leading Back (or switcher button at root),
   title = session/window + pane count badge `1/2`, subtitle = window/pane
   context/dir/command; title tap opens **Pane switcher sheet**; tools: bell/
   alert if data exists, `⋯` Pane & tab sheet, `+` new window/pane if
   supported; slim to title when keyboard is visible.
2. **Pane switcher sheet** at Medium: extract `_PaneLayoutVisualizer` /
   `_PaneLayoutPainter` from `terminal_screen.dart` into a shared widget and
   reuse it (plus `PaneChooserDialog` where appropriate) for the visual pane
   layout; add pane/session/window lists (44 px rows, selected pane neutral
   plate), existing switch actions; add/rename/resize actions in a "This
   pane" group; do not duplicate backend logic — call existing screen
   methods.
3. **Pane & tab sheet** (`⋯`) at Medium: share-style header, search/palette
   entry if available, quick tiles without boxes, grouped rows for pane/
   window/tab actions (split, new window, resize, rename, close/kill
   destructive last) using existing handlers.
4. **Long-press blank terminal** (not selection) opens **Terminal Actions
   sheet** at Medium per `phone-shell.md` §6: tiles Paste / Select/Copy /
   Find (only existing features), nav keys Home/End/PgUp/PgDn (if supported
   by encoder), rows History/Clear/Reconnect/Restart (existing only),
   destructive confirm naming pane. No split/zoom/park/keycaps here.
5. **Key row** (`MuxKeyRow`) replacing `SpecialKeysBar` visuals: 48/96 px
   height above keyboard, `esc tab ctrl alt ← ↓ ↑ → Paste Enter Hide`,
   horizontal scroll, caps radius 8/`fill2`, press tint no dip no haptic;
   Ctrl latch→named chords cross-fade, double-tap lock; Alt latch; swipe up
   arrows Home/PgDn/PgUp/End; hold ↑ 400 ms History; custom keys second row
   preserving existing custom key execution; keep keyboard focus/typing
   engaged when tapping caps; respect `viewInsets` so pane stops at key row.
6. Preserve existing terminal behaviours covered by tests: polling,
   scroll/scroll-to-bottom, pinch zoom, selection/copy, paste, resize
   dialog, pane chooser, image transfer, custom keys, herdr/tmux flows.
7. Tests: key latch/lock/gesture widget tests; sheet opening via long-press
   and `⋯`; top bar slim mode; pane switcher selection invokes existing
   actions; all terminal tests green.

**Acceptance:** terminal screen screenshots match the mobile reference
viewports (`phone-shell.md` §13); no behaviour regressions; `make analyze`
and `make test` pass; terminal tests preserved.

---

### Phase 4 — Polish, palette, visual tests, cleanup

**Goal:** finish remaining secondary screens and lock the design in.

**Files:**
- `lib/screens/file_browser/file_browser_screen.dart`,
  `lib/screens/file_browser/widgets/{file_action_menu,file_list_tile,path_bar}.dart`,
  `lib/screens/terminal/widgets/terminal_zoom.dart` (if any chrome), and any
  other secondary/preview screen that exists on the branch
- optional palette bottom sheet (`view/palette` equivalent:
  session/window/pane/commands search), optional `MuxActionPill` use on file
  browser/content screens
- remove legacy `DesignColors` imports/usages, delete compatibility fields
- add golden/visual widget tests under `test/goldens/` (or extend existing
  tests) with `390×844` and `390×420`
- update `docs/ui-guidelines.md` or link it to these docs (already has a
  pointer in the PR that adds these docs)

**Tasks:**
1. Restyle file browser and any remaining secondary screens/dialogs with
   tokens, grouped rows, top bar, sheets; keep actions/logic.
2. Polish motion/haptics: sheet springs, drawer-free page transitions, row
   presses, ctrl latch; honour `MediaQuery.disableAnimations`.
3. Accessibility pass: semantics labels on all icon buttons, 44 px targets,
   focus order in sheets, contrast check light/dark.
4. Golden/widget tests for stable screens at reference viewports; record
   light/dark images. Remove stray Material default widgets and legacy
   palette references (`rg 'DesignColors|Color\(0xFF' lib/screens lib/widgets`
   should find only theme/token definitions and justified terminal colours).
5. Update l10n and screenshots in `docs/screens/` only if requested by the
   maintainer; do not mass-replace screenshots without a task.

**Acceptance:** `make analyze`, `make test` green; no legacy palette; visual
specs covered by tests; final PR lists any remaining deviations.

## 4. Agent task briefs (copy-paste)

Use these as the complete prompt for a coding agent; replace `<phase>` and
paths if the branch drifted. Agents must read the docs in the repo first.

### Phase 0 brief

> Refactor the theme foundation in this repo following
> `docs/design-system/README.md`, `design-tokens.md` and
> `components.md` §0. Work only on Phase 0 from
> `docs/design-system/muxpod-migration.md`: add `MuxTokens` (light/dark,
> fills, lines, radii, spacing, motion), rebuild `AppTheme` on it
> (`lib/theme/app_theme.dart`), map `DesignColors` to the new palette for
> compatibility, update default `TerminalTheme` values only, add
> `MuxPress`, and update/extend `test/theme/app_theme_test.dart` preserving
> its progress-track intent. Do not change screens, services, providers,
> dependencies or `analysis_options.yaml`. Verify with `make analyze` and
> `make test`, and report changed files + results.

### Phase 1 brief

> Implement Phase 1 from `docs/design-system/muxpod-migration.md` using
> `design-tokens.md`, `components.md` §1–§4 and `phone-shell.md` §10. Add
> `MuxBottomNav` (flat 5-tab bar; delete the gradient/glow center FAB;
> keep `currentTabProvider`), shared `MuxTopBar`, `MuxSection`/`MuxRow`,
> buttons/badges, and restyle Dashboard, Servers, Alerts, Keys and Settings
> roots accordingly. Preserve provider/action logic and l10n (add en/ja keys
> for new strings). No services/providers changes, no new packages. Verify
> with `make analyze` and `make test`; attach light/dark 390×844
> screenshots and report results.

### Phase 2 brief

> Implement Phase 2 from `docs/design-system/muxpod-migration.md` using
> `components.md` §5–§9 and §13. Build `MuxSheet` (two detents, drag/spring,
> dismiss rules, pushed pages, keyboard refit, focus trap), `MuxTextField`,
> `MuxSwitch`, confirm strip and `MuxToast`; migrate `lib/widgets/dialogs/*`,
> `lib/screens/settings/pickers/*`, search field, connection form, key
> generate/import and custom keys screens off default Material modal chrome
> while preserving exact return values/validation/actions. Add widget tests
> for detents/dismiss/latch/keyboard, keep existing dialog tests passing.
> Verify `make analyze` and `make test`; report results.

### Phase 3 brief

> Implement Phase 3 (terminal phone shell) from
> `docs/design-system/muxpod-migration.md` using `phone-shell.md` and
> `components.md` §1, §5, §9. Refactor
> `lib/screens/terminal/terminal_screen.dart` chrome only: `MuxTopBar`
> (slim at keyboard), Pane switcher sheet, Pane & tab (`⋯`) sheet,
> long-press Terminal Actions sheet, and replace `special_keys_bar.dart`
> visuals with `MuxKeyRow` (latches, arrow swipe gestures, history hold,
> custom keys row). Do not change polling, SSH/tmux/herdr logic or
> providers. Preserve all terminal tests; add widget tests for new
> chrome/key row; verify `make analyze` and `make test`; attach screenshots
> at 390×844 and 390×420 (keyboard).

### Phase 4 brief

> Implement Phase 4 from `docs/design-system/muxpod-migration.md`: finish
> file browser/markdown preview/secondary screens with tokens and grouped
> rows, add the optional bottom-rising palette if in scope for your branch,
> remove legacy `DesignColors` usage and compatibility fields, add
> golden/widget tests for 390×844 and 390×420 light/dark, run an
> accessibility/contrast pass (44 px targets, semantics, focus trap), and
> verify `make analyze` + `make test`. Report remaining deviations and
> screenshots.

## 5. Known pitfalls / review checklist

- **Do not copy upstream files over the fork**: the fork is 127 commits
  behind upstream and has its own commits; preserve fork behaviour and file
  layout, only restyle.
- **`home_screen.dart` center button** is tappable via its own
  `GestureDetector` and `currentTabProvider`; removing it must keep
  `currentTabProvider` indices/state (Dashboard = index 2).
- **`test/theme/app_theme_test.dart`** compares against
  `DesignColors.primary`; when the palette changes update assertions to the
  new token values while keeping `secondaryContainer != primary` (progress
  track visibility).
- **Terminal screen is 9 000 lines**: extract chrome/keys/sheets into
  widgets; never rewrite `_TerminalViewData`, polling, SSH command builders,
  selection, zoom or resize logic in the same PR. Keep rebuilds isolated
  (ValueNotifier/select/const); terminal updates at ~100 ms interval must
  not rebuild the whole screen chrome.
- **Keyboard and key row**: don't steal focus from the terminal input when a
  cap is tapped; check `MediaQuery.viewInsets` in golden tests (390×420).
- **Fonts**: if switching to Geist, verify it renders offline and keep the
  OFL license; do not break the user's terminal font settings or existing
  bundled fonts (HackGen, UDEVGothicNF, FiraCode, JetBrainsMono,
  Inconsolata, etc.).
- **l10n**: both `app_en.arb` and `app_ja.arb` must contain every new key;
  run `flutter gen-l10n` (or `flutter pub get`) after editing; avoid
  hard-coded English in widgets.
- **No Material leftovers in touched files**: no default `Card`,
  `ListTile`, `InkWell` ripple, `ElevatedButton` gradient/glow,
  `showModalBottomSheet` default shape/drag handle, `SnackBar` default
  style, `AlertDialog` default layout. Use the recipes in `components.md`.
- **Do not invent features** (e.g., a new protocol, lenses, a daemon, command
  palette if not requested) in a UI phase; keep scope to visuals/interaction
  of existing functionality.
- **Screenshots/manual check**: run `flutter run` on an emulator/device or
  widget tests at 390×844; review dark and light, long titles ellipsizing,
  and keyboard-up layout.
