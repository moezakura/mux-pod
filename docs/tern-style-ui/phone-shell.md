# Tern phone shell and the MuxPod terminal screen

Normative UX spec for the mobile shell. It describes Tern v1.0.4's phone
shell (`app/tern/src/view/phone.rs`, `phone_nav.rs`, `phone_actions.rs`,
`phone_sheet.rs`, `phone_new.rs`, `phone_search.rs`, `phone_switch.rs`,
`phone_swipe.rs`, `phone_watch.rs`, `block_pill.rs`, `extrakeys.rs`;
`app/tern/styles/phone.css`, `phone-layout.css`, `phone-sheet.css`,
`touch.css`, `block-pill.css`, `extrakeys.css`) and states exactly what
MuxPod copies.

## 1. Decision: MuxPod keeps the 5-tab app shell

Tern's phone shell is a **single-window workspace**: no bottom tab bar, a
top bar and a drawer holding sessions/tabs. MuxPod is a tmux/herdr client
with its own product-level sections (Servers, Keys, Dashboard, Alerts,
Settings) and a bottom navigation. Replacing it with a drawer would change
navigation for no visual gain.

Therefore:

- **Keep** the 5-tab bottom navigation, restyled per `components.md` §2.
- **Apply Tern's phone shell to the terminal screen**: 52 px top bar,
  title over context, 44 px actions, two-detent sheets, latched key row,
  long-press terminal actions, bottom-rising palette (optional Phase 4).
- **Apply Tern's page/row/sheet system to every tab and pushed screen**.
- The drawer spec in §4 is reference only; **out of scope** unless a later
  task explicitly asks for a session drawer.

## 2. Reference geometry and breakpoints

- Reference device: **390×844 pt @3x** (iPhone-class). Keyboard-up test
  viewport: **390×420 pt @3x** (Tern golden `phone.txt`).
- Tern shell switches to the phone layout when width ≤ **600 px** (`COMPACT`)
  or on an Android unfolded foldable: a screen at least **600 dp across**
  (`smallest >= 600`) whose window's longest side is **< 960 dp**
  (`UNFOLDED = 960`) — an unfolded foldable phone, short of tablets. A phone
  on its side (under 600 dp across) and tablets keep desktop layouts. MuxPod:
  use the phone layout on phones; keep the existing responsive/foldable
  handling (`lib/screens/settings/settings_breakpoints.dart` and current
  foldable support), and apply the touch ladder to touch tablets.
- Safe areas: top safe inset is added to the 52 px top bar
  (`--ph-top: 52px + top inset`); bottom safe inset is respected by bottom
  navigation, sheets, key row and floating pills (never draw controls under
  the home indicator; content/terminal may run under it only where Tern
  does, with controls floating above).
- Phone chrome keeps its size regardless of the user's terminal font size:
  pinch zoom changes terminal text, not the bars/buttons.

## 3. Top bar (terminal and pushed screens)

Phone shell exact behaviour (`phone.rs`, `phone_nav.rs`, `phone.css`):

- **Height** 52 px + top safe inset; **slim** to 44 px + inset when the
  software keyboard is up (window short of ~520 px): only the title remains.
- Background `bg3` (the pane's own surface, never darker than it) with an
  optional 16 px scroll-edge fade underneath that fades in as content scrolls
  under it (`--ph-edge`, animation range 0–24 px).
- `ph-menu`: 44×44 circular `fill2` button showing the active tab's icon;
  pressed scale `.94` immediately, restores with 0.3 s `out`. In a child
  page it becomes **Back**: `‹ Parent name` in `accentInk`, 17/22, max 30%
  of bar width, 44 px tall, radius 8; pressing tints `fill2` and scales
  `.97`. **Hold** opens a menu of every level above plus Home/drawer.
  The Deck and Back swap with a spring rise (`phNavIn`, 0.7 s
  `spring(500ms, .15)`).
- **Title block** (`.ph-head`): min 44 px high, min width 120, padding 3×8,
  radius 12, hold-style press (`--tp-hold-wide`). Two lines:
  - line 1 (`.ph-t`): tab/pane title 17/22 w550, letter-spacing −0.02em,
    `t1`, ellipsis, optional split-pane count `1/2` badge (13/18 tabular
    `t3`, radius 6, padding 0 6) and 11 px chevron.
  - line 2 (`.ph-sub`): where the focused pane is — directory (path muted
    `t4`, leaf `t2`) or running command beside a live status dot, or the
    child page's own context; 13/16 `t3`, ellipsis.
  - Tapping the title block opens the **switcher** sheet (`phone_switch`):
    this tab's panes + Add pane, the session's other tabs, Parked for later.
- **Page tools** (`.ph-page-tools`): up to two page-specific 44×44 actions.
- **Global tools** (`.ph-tools`): bell with inbox badge (iOS) / attention
  indicator, `⋯` (pane & tab sheet), `+` New tab/window. Each 44×44,
  radius 8, icon 19 px `t2`; pressed `fill2`. Insets adapt so the title
  keeps ≥ ~12 chars on a 390 pt screen.
- Long-press (`-stencil-hold`, 0.96/0.97 press-in pop): bell → Attention
  (if present), `+` → secondary creation action (Tern: Carly). Apply only
  if MuxPod has a meaningful secondary action; do not invent one.

### MuxPod terminal top bar mapping

- Leading 44 button: `Back` to the previous route (MuxPod terminal is often
  a pushed route from Dashboard/Servers). If the terminal is a tab root,
  use a switcher/session icon button that opens the session/window/pane
  switcher sheet.
- Title line 1: `{tmux/herdr session}` or active window title (`w1: vim`),
  with count badge `paneIndex/total` / `1/2` when a split layout exists.
- Title line 2: `{window} · {pane}` context + directory/command if known
  from existing data; otherwise `connection name`.
- Title block tap: opens **Pane switcher sheet** (Medium): visual pane layout
  (extract the existing `_PaneLayoutVisualizer`/`_PaneLayoutPainter` classes
  from `terminal_screen.dart` into a reusable widget; `PaneChooserDialog` in
  `lib/widgets/dialogs/pane_chooser_dialog.dart` is the existing pane picker)
  + panes list + sessions/windows lists with the existing navigation actions;
  rows 44 px; selected pane marked with a neutral plate; add/rename/resize
  actions in a separate "This window/pane" group.
- Tools on the right: bell/alert indicator if data exists; `⋯` opens the
  **Pane & tab sheet**; `+` opens New window/pane (if supported by backend).
  Keep to ≤3 actions on narrow phones; overflow into `⋯`.
- Slim when keyboard is visible: title only (no subtitle/actions/tools).
- Use `MuxTopBar` widget; never Material `AppBar` default.

## 4. Drawer (reference only — out of scope for v1)

Tern's drawer is documented so a future session drawer matches the same
feel; do not implement it in the UI-refactor phases without a separate task.

- The window card (`#tn-ph-win`) slides right by the drawer width, shrinks
  by **10%** (`SHRINK = 0.1`), rounds corners to **36 px** (`ROUND = 36`),
  while the drawer comes from behind with **30%** depth
  (`DEPTH = 0.3`) and a scrim dims the card. Width `min(320px, 84vw)`.
  The slide transition is **`SLIDE_MS = 420 ms`**.
- Gestures: pull from the left edge 1:1; release settles by distance and
  velocity (`FLING = 0.35 px/ms` = the speed that commits in the drag's
  direction regardless of distance); the release spring uses a **0.5 s
  response** (`SETTLE_RESPONSE = 0.5`) with no overshoot normally, and a
  **`FLING_ZETA = 0.7`** damping ratio (a little bounce) when a hard fling
  open exceeds **`HARD_FLING = 4.0` drawer-widths/s**. Cancellation restores
  the prior state; scrim tap/Esc/Back closes; Android Back backs out of
  child pages first, then opens/closes drawer.
- Content: host header card (avatar/host/chevron), inline search takeover,
  cards toggle, "needs you" tabs first (tinted/ordered until seen), sessions
  heading their tabs with status chip or running clock (`14s`, `4m`, `1h 3m`,
  ticking only while visible), split-tab panes under a tree guide; swipe
  left = Park/Close; long-press tab = menu; cards show last thumbnail;
  footer actions New session / Parked / Files / Settings.

## 5. Sheets

Use `MuxSheet` from `components.md` §5 everywhere. Behavior specific to the
phone shell:

- **One sheet implementation** for pane/tab actions, sort, pickers,
  confirmations, hosts, settings sub-pages.
- **Pane & tab sheet (`⋯`)** opens at **Medium**:
  - share-style header (44 px leading icon tile + title = pane/window name,
    sub = `tab · directory` or connection, Done on the right);
  - search row (tap opens palette/search);
  - 4 quick tiles (icon over label, **no tile boxes**): Files, Git/Find/etc.
    only for MuxPod capabilities — use the tiles for existing quick actions
    (e.g. Paste, Resize, History, New window) if Files/Git do not exist;
  - sections "This pane" / "This window" / "This tab" with 44 px rows:
    rename, move/switch, resize, split, close pane/window; destructive rows
    last in `bad`;
  - each row executes the same action as existing menus/dialogs — no
    duplicated business logic.
- **Actions open a sheet or close it first:** rows that open another UI
  close the current sheet then present the next; rows that mutate stay open
  only if the state remains valid (a rename may stay; a close closes).
- Confirmations: in-sheet confirm strip or a Medium sheet, never a centered
  dimmed dialog for a contextual prompt.
- **Pushed pages inside a sheet**: Back names the parent, slide from 30%
  width, Esc/Android Back pops one level.
- **Keyboard:** sheet grows above the keyboard, focused field revealed above
  pinned foot; Done applies and closes.

## 6. Terminal Actions sheet (long-press blank terminal)

Tern opens this at **Medium** on a long press on a shell's blank space (not
on text selection). Spec from `phone-terminal-actions-sheet.txt`:

- Quick tiles: Paste, Select Output, Find (icon over label, no boxes).
- Navigation keys not in the key row: Home, End, PgUp, PgDn (as rows or a
  compact button group).
- Rows naming what they act on: Command History…, Insert Path…, Open
  Scrollback in Editor, Fold Long Output (as in Tern `phone_actions.rs` /
  `phone-terminal-actions-sheet.txt`).
- Footer group: Clear Screen & Scrollback (confirm naming scope), Restart
  Shell.
- No splits, zoom, park or keycaps in this sheet (`phone_shell`: splits/zoom
  belong to the pane/tab sheet).

### MuxPod mapping

Keep the same sheet shape and items that exist in MuxPod:

- Tiles: **Paste**, **Select output / Copy** (if supported), **Find**
  (if supported — otherwise omit).
- Keys row(s): Home, End, PgUp, PgDn (send existing keys through the key
  encoder; keep labels sentence case).
- Rows: Command history (if MuxPod has history/scrollback actions), Clear
  screen & scrollback (confirm with the pane name), Restart shell / Reconnect
  (only if these actions exist), any existing tmux scroll/copy-mode actions.
- Do **not** put split/new-window/resize/rename/kill here; those live in the
  `⋯` Pane & tab sheet so the long-press sheet stays about terminal output.
- Sheet header: share-style lead icon, title = pane label, sub = window /
  session / connection, Done.
- Destructive actions at the bottom in `bad`, with confirm naming the pane.

## 7. Key row (above the software keyboard)

Exact spec in `components.md` §9. Summary of Tern behavior to copy:

- Default caps: `esc tab ctrl alt ← ↓ ↑ → Paste Enter Hide keyboard`;
  height 48 px (96 px with custom keys row); horizontal scroll, no
  scrollbar; caps tint on press with no dip and no haptic.
- Ctrl latch → caps cross-fade to named chords (`^C stop`, `^R search`, …);
  double-tap locks; alt one-shot latch; arrow swipe-up = Home/PgDn/PgUp/End;
  hold ↑ 400 ms = History at a prompt; custom keys row above built-ins.
- When the keyboard appears, pane bottom = key row top; typing stays
  engaged; tapping caps must not dismiss the keyboard.
- MuxPod already has `special_keys_bar.dart` + custom keys; preserve the
  custom-keys feature and hook `CustomKeysProvider`, but replace visuals and
  add latch/gesture behavior. Keep one implementation (no second keys bar).

## 8. Floating action pill & change capsule

`components.md` §10. Tern shows it only on data/tool blocks, not on the
terminal. Apply in MuxPod where a content screen has a single next action
(e.g. file browser upload/download/refresh, custom keys editor save). Never
add a second floating bar alongside the key row or bottom nav.

## 9. Bottom-rising palette (optional Phase 4)

Tern's phone palette (`cmdk`) rises from the bottom as a modal sheet:

- Full-width bottom sheet, modal glass/opaque `bg6`, scrim dim; rows 44 px,
  gap 12, icon slot 28 px (generic icon 20 px); label 17/22 w500, meta
  13/18 `t3`; group headers 13 px; hidden keyboard hint footer on touch.
- Scopes/groups: sessions, windows, panes, commands (MuxPod: session/window/
  pane switch, new window/pane, resize, paste, find, settings). Pre-ranked
  rows with stable keys; fuzzy match on labels and `>` prefix for commands.
- If implemented, replace the pane/session chooser dialogs with this palette
  + sheets; do not leave both patterns competing.

## 10. Visual states for MuxPod screens (adaptation notes)

- **Dashboard**: top bar title "Dashboard" + subtitle meta (servers/active
  sessions); optional 4-tile stats strip only if data exists; grouped rows
  "Recent" (server icon/name, relative time, status dot) with tap to
  reconnect; empty state with "Add server" primary action.
- **Servers**: top bar + search/add action; flat groups per connection
  (name/host + status dot); session rows under the expanded server with
  tree guide; swipe actions for session attach/new window; connection card
  becomes a section header row, not a heavy card; keep expand/collapse logic
  and all existing actions in the `⋯` sheet.
- **Alerts**: top bar + filter segmented (All/Bell/Activity/Silence);
  grouped alert rows with semantic dot + meta; tap jumps and clears;
  empty state “No alerts” calm; no red-filled rows.
- **Keys**: top bar + primary "Generate" action/sheet; grouped rows for keys
  (title, fingerprint/type meta, chevron); import/generate pushed pages or
  sheets with one primary foot; keep secure storage flows untouched.
- **Settings**: keep categories/search/master-detail behavior; restyle to
  grouped sheets/lists (§3), 44/56 rows, section headers 13/16, switches,
  pickers → Medium sheets; search field per §6. Settings pages pushed from
  category list with accent Back like Tern.
- **File browser**: top bar with Back/title/sub, grouped file rows (44/56),
  folder/file icons 20 px, transfer progress rows, action pill only if a
  clear single primary action exists (`file_browser_screen.dart`,
  `file_browser/widgets/{file_action_menu,file_list_tile,path_bar}.dart`).
  Any existing markdown/preview view on the branch follows the same
  type/colour tokens with code blocks on a `bg1` well.
- **Custom keys editor**: grouped list rows 44/56, key chord display in
  tabular mono, edit as pushed sheet/page with primary Save, destructive
  delete `bad`.

## 11. Motion, gestures, haptics summary

| Gesture/transition | Spec |
|---|---|
| Row/card press | Tint `fill2` immediately, fade 300 ms `out`; no dip |
| Compact button press | Tint + `scale(.97)` ~100 ms; release 300 ms `out` |
| Nav leading button press | `scale(.94)` immediately |
| Sheet drag | 1:1 on grabber/header (Medium body / Large top); rubber-band past top; detent haptic `selectionClick` |
| Sheet settle | Spring ~500 ms critical; close if >30% below lowest detent or >1000 px/s downward flick; exit ~250 ms |
| Sheet pushed page | Slide from 30% width, 180–250 ms `out`; Back pops one |
| Drawer (future) | Slide 420 ms (`SLIDE_MS`), scale .9, radius 36, depth .3; `FLING = 0.35 px/ms` commit speed; 0.5 s spring response (`SETTLE_RESPONSE`), `FLING_ZETA = 0.7` only on hard fling open (`HARD_FLING > 4.0` drawer-widths/s) |
| Edge back (child page) | Pull 1:1 from left edge; past halfway or fling pops (`lightImpact`); parent arrives from left; leave 180 ms / settle 600 ms |
| Hold actions | Press-in 0.96/0.97, pop back on menu; `mediumImpact` |
| Ctrl latch / lock | `selectionClick` latch, `mediumImpact` lock; caps cross-fade 200–300 ms |
| Theme switch | Instant or one 260 ms window cross-fade; no per-node animation |
| Reduce motion | Remove travel/scale/spring; keep short fades; honour `MediaQuery.disableAnimations` |

## 12. Reference Tern golden scenarios (external, Tern v1.0.4)

Use these as the screen-by-screen visual/behaviour spec when implementing
MuxPod equivalents (paths relative to Tern repo `stencil-hq/tern` tag
`v1.0.4`):

| Scenario | What it pins |
|---|---|
| `app/tern/goldens/phone.txt` | 390×844 shell: top bar, split pane count, drawer slide, pushed settings pages, palette, slim bar at 390×420 keyboard |
| `phone-shell-top.txt` | Deck + title/place + split count + bell/⋯/New; title opens switcher (panes + Add pane, tabs, Parked) |
| `phone-shell-drawer.txt`, `phone-shell-search.txt`, `phone-shell-new.txt`, `phone-shell-watch.txt`, `phone-shell-hosts.txt` | Drawer, search takeover, new session, PiP watch, hosts |
| `phone-terminal-actions-sheet.txt` | Long-press terminal Actions sheet at Medium: tiles, nav keys, actions, clear confirmation, restart |
| `phone-terminal-actions-keys-{ctrl,locked,full,prompt}.txt` | Key row latch/lock/full/prompt states |
| `phone-terminal-actions-{history,find,links,run-*,select-*}.txt` | History, find, links, run-state overlays, selection |
| `phone-attention-{banner,sheet,swipe,done,cold,link}.txt` | Attention inbox/banner/sheet/swipe |
| `phone-blocks-{sqlite,board,notebook,browser,procs}-*.txt` | Block action pill, change capsule, swipe/menu patterns |
| `phone-omp-composer-tree.txt` | Composer/chat layout (if a terminal input composer is built) |

## 13. MuxPod acceptance viewports and scenarios

Add widget/golden tests (or manual screenshot checks in the PR) for:

- **390×844 @3x, light + dark**: terminal screen idle, keyboard hidden;
  top bar title/sub/count; active pane.
- **390×420 @3x (keyboard up)**: slim top bar; key row at 48 px; pane
  resized above the key row; ctrl latched showing chords; ctrl locked.
- **390×844**: Pane & tab sheet at Medium; Terminal Actions sheet at
  Medium; sheet dragged to Large (radii/inset/opacity morph).
- **390×844**: pane switcher sheet with visual pane layout; session/window
  lists.
- **430×932**: same screens on a large phone (no clipped titles; top bar
  actions fit).
- **768×1024 / foldable**: touch sizes preserved; two-pane settings layout
  remains usable.
- **Tabs**: Dashboard, Servers, Alerts, Keys, Settings in light/dark;
  bottom nav flat, 44 px targets, no gradient/glow.
- **States**: empty/error/loading for Dashboard/Alerts/Servers; destructive
  confirm for close/kill.

Capture screenshots at 3× for visual comparison (Flutter `matchesGoldenFile`
for stable widget trees once the first pass stabilises).
