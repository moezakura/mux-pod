# Tern-style mobile UI refactor contract

**Audience:** coding agents and human reviewers working on `labi-le/mux-pod`.
**Status:** normative design contract, not a wish list.
**Fork snapshot:** `main` at `c33d0fd` (the PR that adds these docs is based on
this commit). File paths can drift after upstream merges; verify with `rg`
before editing.

## Mission

Make MuxPod's Android/iOS Flutter UI feel like Tern's phone shell:

- a calm, native, touch-first interface in the **Geist Glass** visual
  language (see `design-tokens.md`);
- iOS-like touch sizing (44/56 px rows, 17 pt body, sheets with two detents,
  latched key row, floating 56 px action bar);
- no Material 3 visual defaults (no ripples, no tinted `Card`/`Elevation`,
  no `ListTile` default padding, no default `showModalBottomSheet` chrome,
  no gradient/glow FABs);
- one primary action per view, colour only where it means something,
  hairline separators instead of boxed cards.

MuxPod is a tmux/herdr-over-SSH client, not a desktop session mirror. The
visual system and interaction grammar come from Tern; the information
architecture stays MuxPod's.

## Product decision (do not re-litigate in a UI PR)

**Keep MuxPod's 5-tab bottom navigation** (Servers, Keys, Dashboard,
Alerts, Settings). Do **not** replace it with Tern's drawer shell. The
drawer is documented in `phone-shell.md` only as a reference for a possible
future session drawer.

Adopt Tern's phone-shell patterns inside the app:

- the **terminal screen** is the main Tern-style screen: 52 px top bar,
  title over context, 44 px actions, bottom sheets at Medium/Large, latched
  key row, long-press terminal actions, optional bottom-rising palette;
- every top-level tab gets a Tern-style page header and grouped 44/56 px
  rows, neutral selection plates, hairline separators, and one primary
  action;
- all overlays (pickers, confirmations, forms where practical) use the
  shared two-detent sheet described in `components.md`;
- light and dark themes come from the same tokens and both must look
  finished.

## Read order

1. [`design-tokens.md`](design-tokens.md) — colours, type, spacing, radii,
   motion, haptics, exact values and Flutter mapping.
2. [`components.md`](components.md) — component recipes and behaviour
   (press feedback, rows, top bar, bottom nav, sheet, key row, action pill,
   buttons, states).
3. [`phone-shell.md`](phone-shell.md) — Tern's phone shell anatomy translated
   to MuxPod: terminal top bar, sheets, key row, gestures, reference golden
   scenarios, acceptance viewports.
4. [`muxpod-migration.md`](muxpod-migration.md) — file-by-file migration map,
   phase plan, copy-paste task briefs for agents, tests and definition of done.
5. [`reference/theme.css`](reference/theme.css) — verbatim Tern v1.0.4 token
   stylesheet; use it when a value is missing from the tables.
6. [`reference/NOTICE.md`](reference/NOTICE.md) — MIT/OFL/ISC attribution.

## Hard rules

- **Single source of truth for design values:** tokens live in `lib/theme/`.
  New screen/widget code must read colours, type, radii and spacing from the
  token extension (`context.mux` / `MuxTokens`), never from raw `Color(0x…)`
  or ad-hoc `TextStyle` literals.
- **Do not touch behaviour:** SSH, tmux/herdr commands, polling, ANSI parsing,
  providers, storage, deep links, notification rules and backend adapters stay
  functionally unchanged. UI refactors must preserve all existing contracts.
- **No Material defaults:** replace ripple with `MuxPress`, do not use raw
  `Card`, `ListTile`, `showModalBottomSheet`, `SnackBar`, `AlertDialog` chrome
  without the token-styled wrapper described in `components.md`.
- **One primary action per view.** It is the solid accent pill/button; all
  other actions are default, quiet or danger.
- **Colour only for meaning.** Selection rows are neutral plates (`--fill-3`),
  never accent-filled. Colour a dot, badge or word, not a whole row.
- **Touch targets ≥ 44 px** for every tappable row/icon; compact chips may be
  32 px tall only inside bars where a 44 px hit box is provided.
- **Text and l10n:** use existing `context.l10n` strings. New user-visible
  strings go into both `lib/l10n/app_en.arb` and `lib/l10n/app_ja.arb`
  (`l10n.yaml` generates `app_localizations.dart`). Never hard-code UI copy.
  Sentence case, no ALL CAPS.
- **No new dependencies** unless the task explicitly requires one; prefer
  Flutter/Dart primitives and existing packages. Do not change
  `analysis_options.yaml` to silence lints.
- **Naming:** no `utils/`, `helpers/`, `common/` folders (repo constitution).
  New widgets live in `lib/widgets/` with descriptive names
  (`mux_sheet.dart`, `mux_list_row.dart`, `mux_key_row.dart`, …).

## Agent workflow

1. Read this file and the two docs relevant to your phase; read the target
   files and their tests.
2. Work on **one phase slice per PR/branch** from
   `muxpod-migration.md` (Phase 0 is a hard prerequisite for the rest).
3. Keep the diff focused; extract widgets instead of rewriting 9 000-line
   files. Preserve existing comments/doc comments.
4. Verify before claiming completion:

   ```bash
   make analyze                           # flutter analyze
   # CI parity (what .github/workflows/ci.yml runs):
   flutter test --exclude-tags=repro
   make test                              # plain `flutter test` (includes test/repro)
   # targeted while iterating, e.g.:
   flutter test test/theme/app_theme_test.dart
   flutter test --exclude-tags=repro test/screens/terminal
   ```

   `test/repro/` suites are tagged `repro` in `dart_test.yaml` and assume a
   local sshd at `127.0.0.1:22`; if they fail for environment reasons only,
   use the CI-parity `--exclude-tags=repro` command and name the exclusions
   in the PR. Live-sshd suites that need Docker can be excluded with
   `--exclude-tags=live-sshd` likewise, with a note. `make build-apk` fails
   at signing in a clean checkout (no keystore); that is expected and not a
   code failure. Do not touch the keystore.
5. For every screen you touch: capture before/after screenshots in light and
   dark at 390×844 and with the keyboard up at 390×420 if applicable. Add or
   update widget/golden tests where practical.
6. Report: files changed, tokens/components introduced, screens affected,
   verification commands and results, and any intentional visual deviation.

## Definition of done for a UI phase

- [ ] `make analyze` passes with no new warnings.
- [ ] `flutter test --exclude-tags=repro` passes (CI parity; `make test` /
      plain `flutter test` also passes except documented environment-only
      `repro`/live-sshd failures named in the PR).
- [ ] Existing tests updated rather than deleted where visual structure
      changed — explicitly: `test/theme/app_theme_test.dart` (keep its
      progress-track intent), `test/screens/terminal/*_test.dart`, and
      affected `test/widgets/*` — and all behaviour assertions preserved.
- [ ] No raw colours, ad-hoc font sizes, or Material default chrome added in
      touched UI code; values come from tokens.
- [ ] Light and dark both verified; 44 px touch targets; sentence case; l10n
      keys in en + ja.
- [ ] Theme regression test updated only where the palette intentionally
      changed, keeping its intent.
- [ ] Screenshots attached (before/after, dark/light) and remaining phases
      listed as follow-ups — do not expand scope silently.

## Provenance

Design values come from **Tern v1.0.4** (`stencil-hq/tern`, MIT, Copyright
2026 Stencil Labs, Inc.). Token stylesheet copied with attribution; see
`reference/NOTICE.md`. Tern's Rust engine, daemon, Surface Protocol and
command lenses are **out of scope** — this is a Flutter visual/interaction
port, not an architecture port.
