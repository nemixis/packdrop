---
name: PackDrop
description: Open boosters, fill binders — a risograph print-shop card album in the browser
colors:
  ink: "#141319"
  ink-2: "#1E1C26"
  ink-3: "#2A2733"
  paper: "#F6EEDC"
  paper-2: "#E9D8B4"
  red: "#F0452F"
  red-deep: "#C42F1B"
  gold: "#FFC63D"
  brass: "#C08A3E"
  teal: "#1E7F76"
  silver: "#C8D0D8"
  bronze: "#C58A56"
  night: "#070910"
  night-2: "#0D1120"
  night-3: "#151A2C"
  crystal: "#4FD8DE"
  text: "#EEF2F9"
  text-dim: "#6E7995"
  line: "#000000"
typography:
  display:
    fontFamily: "Dela Gothic One, Fraunces, Georgia, serif"
    fontSize: "clamp(25px, 6.6vw, 36px)"
    fontWeight: 400
    lineHeight: 0.95
    letterSpacing: "0.01em"
  serif:
    fontFamily: "Fraunces, Georgia, serif"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: 1.2
  ui:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "13px"
    fontWeight: 500
    lineHeight: 1.45
  mono:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "9.5px"
    fontWeight: 700
    lineHeight: 1.3
    letterSpacing: "0.12em"
rounded:
  sm: "2px"
  md: "4px"
  lg: "8px"
  xl: "12px"
  2xl: "16px"
  pill: "999px"
spacing:
  s1: "4px"
  s2: "8px"
  s3: "12px"
  s4: "16px"
  s5: "24px"
  s6: "32px"
  s7: "48px"
components:
  button-primary:
    backgroundColor: "{colors.red}"
    textColor: "{colors.paper}"
    rounded: "{colors.sm}"
    padding: "14px 24px"
    height: "58px"
  button-paper:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{colors.md}"
    padding: "8px 12px"
  card-paper:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{colors.lg}"
    padding: "8px 8px 9px"
  input-field:
    backgroundColor: "{colors.night-2}"
    textColor: "{colors.text}"
    rounded: "{colors.lg}"
    padding: "12px 14px"
  tab-active:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{colors.lg}"
    padding: "7px 14px 6px"
---

# Design System: PackDrop

## Overview

**Creative North Star: "The Risograph Pack Shop"**

PackDrop looks like a small print shop pressed a trading-card game onto cheap cream stock:
flat ink black, one loud red, one warm gold, one teal, halftone dots in the corners, stickers
taped on slightly crooked. Every redesigned screen (packs, reveal, collection album, binders,
exchange, atelier, rewards, leaderboard, profile) shares the same print vocabulary, with
per-screen CSS prefixes (`--shop-`, `--rv-`, `--alb-`, `--bnd-`, `--atk-`, `--exk-`,
`--rwd-`, `--lbk-`, `--pfk-`, `--cx-`) carrying the identical values. The base app shell
(auth gate, notifications, settings, some modal chrome) is a dark "void" theme with a cyan
crystal accent; the print palette sits on top of it per screen.

Hard offset shadows, 2px ink outlines, tilted stamps and paper-grain textures are deliberate.
The page never uses soft glassmorphism, neon gradients, or a generic SaaS card grid.

**Key Characteristics:**
- Cream paper (`#F6EEDC`) on ink (`#141319`), with red (`#F0452F`), gold (`#FFC63D`) and teal (`#1E7F76`) as flat spot colours.
- Black 2px borders and hard 3–6px offset shadows instead of blur.
- Uppercase display and mono labels everywhere; small type is the house style.
- Stickers, stamps and tape: rotated badges (`rotate(-1.2deg)` to `rotate(-2.2deg)`), dashed empty states.
- Per-screen CSS variable prefixes, never a single shared token file.

## Colors

Flat spot-colour print palette over a dark night base.

### Primary
- **Press Red** (`#F0452F`, deep `#C42F1B`): primary CTA fills, active stamps, the pack seal, rarity accents, error emphasis.

### Secondary
- **Spot Gold** (`#FFC63D`): highlights, focus rings (`outline: 3px solid var(--*-gold)`), active shelf cards, NEW ribbons, weekly banner.
- **Press Teal** (`#1E7F76`): uncommon-rarity accent, secondary data chips.

### Tertiary
- **Brass** (`#C08A3E`): atelier metal details, dividers, small labels.

### Neutral
- **Ink** (`#141319`, `#1E1C26`, `#2A2733`): screen backgrounds, text on paper, borders (`--*-ink` as a 2px line).
- **Paper** (`#F6EEDC`, `#E9D8B4`): cards, summary sheets, labels on dark surfaces.
- **Night** (`#070910`, `#0D1120`, `#151A2C`) with **Crystal** (`#4FD8DE`) and **Text** (`#EEF2F9`): the base shell — auth gate, settings, notifications.
- **Silver / Bronze** (`#C8D0D8`, `#C58A56`): leaderboard 2nd / 3rd places only.

### Named Rules
**The Ink Line Rule.** Every paper surface carries a `2px solid var(--*-ink)` border. A paper element without an ink outline does not exist in this system.
**The One Loud Red Rule.** Red is reserved for the primary action, the active stamp and rarity — never for body copy or large backgrounds.

## Typography

**Display / Serif / UI / Mono Fonts:** `Dela Gothic One` display headings (falling back to `Fraunces, Georgia, serif`), `Fraunces` for editorial serif moments, `Inter` for all UI copy, `JetBrains Mono` for labels, counters, prices and stamps.

### Hierarchy
- **Display** (Dela Gothic One, `clamp(25px, 6.6vw, 36px)`, line-height 0.95, uppercase): screen titles (`MY ALBUM`, `THE EXCHANGE`, `THE ATELIER`).
- **Title** (Dela Gothic One, 15–19px or `clamp(15px, 3.6vw, 19px)`): modal and CTA headings.
- **UI Body** (Inter, 11.5–13px, weight 500–800, line-height 1.35–1.5): descriptions, card names, blurbs.
- **Label / Mono** (JetBrains Mono, 8–10.5px, weight 700, letter-spacing 0.1–0.2em, uppercase): kickers, counters, prices, progress, stamps.
- **Serif accent** (Fraunces 16px, weight 700): base-shell titles and notification names.

## Layout

Mobile-first single column up to 1099px, with a fixed bottom tab bar and `--tabbar-clearance: calc(70px + env(safe-area-inset-bottom))` of bottom padding on every screen. At ≥1100px the app becomes a two/three-column grid: an 88px icon rail, the screen, and (on some screens) a `desk-sidebar`. Screen padding: 14px on phone, 20–26px at ≥900px. Spacing scale `4 / 8 / 12 / 16 / 24 / 32 / 48`. Breakpoints used in the CSS: 519px, 620px, 700px, 900px, 1000px, 1099px, 1100px, 1320px.

## Elevation & Depth

Flat ink-on-paper with **hard offset shadows** — no blur on paper elements, deep soft shadows only under floating cards and the reveal.

**Shadow Vocabulary**
- `3px 3px 0 rgba(0,0,0,.55)` — small paper stickers, labels, chips.
- `4px 5px 0 rgba(0,0,0,.5)` — atelier bench / paper cards.
- `3px 3px 0 var(--*-ink)` — summary banner, reward buttons.
- `0 0 0 2px ink, 0 0 0 7px paper, 0 0 0 9px accent` — card frames in the reveal and collection.
- `0 24px 48px rgba(0,0,0,.5)` (`--e3`) — floating sheets in the base shell.

## Shapes

Corners are tight: 2px on stamps, 3–4px on stickers and card frames, 8px on cards and tabs, 10–12px on sheets and modals, 999px on pills (language pill, skip button). Binders read as books: `5px 11px 11px 5px` radii plus a 17px spine. Dashed 2px borders mark empty states and "new" tiles.

## Components

**Buttons.** Primary CTAs are press-red, uppercase display type, ink 2px border, hard 4–5px offset shadow, 52–58px tall (`#advance-btn`, `#pd-cta`); they translate 2px on `:active` and drop the shadow. Secondary buttons are transparent with a 1.5px paper-outline on dark, or paper-filled with ink text on light. Focus is always `outline: 3px solid var(--*-gold); outline-offset: 2–3px`.

**Chips & Tabs.** Tabs sit in a row of 8px-rounded outlines; the active tab is paper-filled with ink text and a 2×2 offset shadow. Shelf chips are pill-shaped ink-2 pills with a red active state.

**Cards.** Paper cards: grain texture + cream gradient, `2px solid ink`, 8px radius, hard 3–4px shadow, hover lifts `translateY(-3px)`.

**Inputs (base shell).** Dark `night-2` fill, 8px radius, light border; `:focus` uses the crystal accent; focus-visible is raised to an explicit gold ring (see `styles.css` note on `.auth-input:focus` outranking `input:focus-visible`).

**Navigation.** Bottom tab bar on phone, 88px icon rail at ≥1100px. Active tab: gold hook mark above, underline animation, label in paper.

**Signature — The Reveal.** Full-screen ink sheet with red radial light, halftone overlay and rotating rays; the pack is cream paper with a red seal; each card is framed `2px ink / 7px paper / 2px accent` where accent encodes rarity (grey common, teal uncommon, gold rare, red mythic). Summary sheet is paper with a tilted red banner.

## Do's and Don'ts

### Do:
- **Do** keep paper surfaces at `#F6EEDC` with a `2px solid #141319` border and a hard offset shadow.
- **Do** use `Dela Gothic One` uppercase for titles and `JetBrains Mono` uppercase for labels and numbers.
- **Do** keep the three spot colours flat: red `#F0452F`, gold `#FFC63D`, teal `#1E7F76` — no gradients between them.
- **Do** give every interactive control a `3px` gold `:focus-visible` outline.
- **Do** respect `prefers-reduced-motion: reduce` (the CSS already disables reveal/tab animations).

### Don't:
- **Don't** use blurred glass, neon glows or soft drop shadows on paper elements — the depth is the offset.
- **Don't** introduce a new accent hue or a fourth spot colour; silver/bronze are leaderboard-only.
- **Don't** use red for long text or large fills — it is the action and rarity colour.
- **Don't** add a new per-screen variable prefix that copies values instead of referencing; the prefixed palettes are a known duplication to unify, not a pattern to extend.
