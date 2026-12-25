# Reference assets and attribution

The files in this directory are derived from the open-source Tern project:

- Project: **Tern v1.0.4** — https://github.com/stencil-hq/tern (tag `v1.0.4`)
- Copyright: Copyright (c) 2026 Stencil Labs, Inc.
- License: MIT (see https://github.com/stencil-hq/tern/blob/v1.0.4/LICENSE)

## What is copied

- `theme.css` — copied verbatim from
  `lib/theme-geist/styles/theme.css` in Tern v1.0.4. It is the token
  contract for the Geist Glass theme and the source for the values in
  `../design-tokens.md`.

## What is only described

All layout measurements, component behaviour, interaction rules and
screen specs in the other `docs/tern-style-ui/*.md` files were written
for MuxPod by reading Tern's source (`app/tern/src/view/phone*.rs`,
`app/tern/styles/phone*.css`, `app/tern/styles/touch.css`,
`app/tern/styles/block-pill.css`, `app/tern/styles/extrakeys.css`,
`app/tern/goldens/phone*.txt`) and are paraphrased requirements, not
copied code.

## Third-party notices inside Tern

If MuxPod starts bundling fonts or icons matching Tern's look, keep the
separate licenses:

- **Geist** (UI font) — SIL Open Font License 1.1. A copy of the font
  and its license must ship with the app if bundled.
- **Ioskeley Mono Term** (Tern terminal font) — SIL Open Font License
  1.1; not required by these docs. MuxPod keeps its own terminal font
  settings and existing bundled fonts (JetBrains Mono, Fira Code,
  HackGen, UDEVGothic NF, etc.).
- **Lucide** icons (Tern's generic icon set) — ISC license. Not required
  if MuxPod keeps its current icon source.
- Tern's CSS also contains a cubic-Bézier solver notice for Chromium
  (BSD-3-Clause) and a Ghostty caret notice (MIT); those apply to Tern
  code, not to the design values restated here.

This documentation is informational and does not change MuxPod's
Apache-2.0 license.
