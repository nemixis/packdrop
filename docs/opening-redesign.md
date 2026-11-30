# The opening — house print direction

Status: **layer rebuilt and driven through the app's own reveal path** (pools
loaded, real pulls rendered). One gap: an actual account-gated `claim_pack`
open was not run — see the last section.

## Why this pass exists

The first opening layer was its own art direction: a navy card with a teal
hexagon on a purple-black room, gold type, teal foil, a rainbow holo. Every
other screen had meanwhile become the card shop — ink room `#141319`, red
lantern light, cream stock `#F6EEDC`, vermilion `#F0452F`, gold `#FFC63D`,
halftone, Dela Gothic One, mono micro-labels. Opening a booster dropped the
player into a different game.

This pass restages the pull as **the same shop after the sale**: the sleeve you
bought, torn open on the counter, the card standing in the lantern light under
the shop's own sunburst print.

## The sequence, as it now runs

| beat | what the player sees |
| --- | --- |
| sleeve (620 ms) | the cream sleeve with one vermilion print band, gold rules, a red wax seal, the PACKDROP masthead and a printed barcode. Gold dust when the tier is high. |
| crack → hand-over | the stage fades up as the sleeve retires |
| card | cream paper mat, ink rule, one printed rarity edge; the printed card back (red hexagon, red inner frame) until it turns |
| front | the artwork, a cream rarity tag with a red rule, `NEW` as a gold sticker |
| summary | a paper sheet on the counter: a vermilion poster banner, the best pull taped on, a ruled haul strip, the red slab |

## What was actually broken (not just off-brand)

Three of these are why the screen looked like a different product, and one is a
plain bug:

1. **The flip rendered a mirrored card back, never the art.** The layer set
   `#rs-card{overflow:hidden}`. Any grouping property on an element with
   `transform-style:preserve-3d` flattens it, so the two faces painted as flat
   planes and the back showed reversed. Measured: `overflow:visible` → the front
   art appears at 180°, `overflow:hidden` → mirrored `READY`. The faces clip
   themselves; the card must stay visible.
2. **The sleeve beat never played.** `.reveal-pack` is `opacity:0` until it owns
   `.active`, and nothing in the engine ever added that class. The pack, its
   crack, its gold dust and `packFloatIn` were all invisible — the reveal opened
   on a bare card. `openReveal()` now shows it, hides the card stage for those
   620 ms, and retires both when the card lands.
3. **The tier hooks were dead code.** The layer keyed rays and glow off
   `#rs-wrap[data-tier]`, written from `cardEl.closest('.rs-card-wrap')` — on a
   detached element, which is always `null`. The engine's own
   `.tier-0…4` classes (from `markRevealTier()`) were the real hooks, and the
   first-card path never called that function at all. Both paths now stamp the
   wrapper.
4. **The sleeve was 210×300.** `.pack` carries an explicit `height:300px` in the
   base sheet, and an explicit height beats `aspect-ratio`, so the "2/3 sleeve"
   rendered landscape.
5. **The card sat behind the room's print.** `.reveal-single` and `.summary-view`
   were static, so the overlay's positioned `::after` sunburst painted over the
   artwork and tinted it red. Both are now positioned at `z-index:1`.
6. **On a phone the primary action was under the dock.** The tab bar is fixed at
   `z-index:60` above the overlay's `20`; the footer now reserves the tabbar
   clearance (measured: CTA 721→773 against a bar at 771, now 679→731).

## Design decisions

- **Rarity is printed, not neon.** No blue/green/violet rings: common is a grey
  rule, uncommon the house teal, rare gold, mythic red, foil gold + a cream-gold
  shimmer. All four inks already exist on the other screens.
- **The mat is the frame.** A 9 px cream mat with an ink rule and a 2 px rarity
  edge replaces the old 4 px ring, so the card reads as a card *on paper* in the
  shop that sells paper.
- **The summary is a sheet, not a list**: paper stock, a poster banner (delivery
  in the shop's type), tape, a ruled strip of pulls, the red slab.
- **Motion stays physical**: sleeve rises, card arrives on transform only (the
  engine owns its opacity), the sunburst turns for 150 s, dust drifts. All of it
  is off under `prefers-reduced-motion`.

## What was verified

- `node tests/jscheck.js` green.
- Real reveal through `__pdRevealCard('cel')` with the pool loaded: card frame,
  paper mat, printed tag, ray tier (`rs-card-wrap tier-3`), sleeve beat
  (`reveal-pack active` at 159 ms → retired at ~2 s), summary sheet with a real
  pull, `#summary-strip` children, CTA above the dock.
- Measured: card 382×533 at 1440, 291×407 at 390; sleeve 320×480 / 289×433;
  summary sheet 560×689 desktop, 354×559 at 390 with `scrollWidth == clientWidth`.
- Tier variants staged by class for common/rare/mythic/foil (the engine gives one
  card per reveal, so the four tiers are not all reachable in one run).

## Not verified

- A real account pack open (`claim_pack` → `open_pack`) was not run here: there
  are no credentials in this environment. Everything above used the app's own
  render path with a locally loaded pool, which exercises the DOM and the CSS but
  not the server round-trip.
- Haptics, sound cues and the pack's canvas particles were not judged — they need
  a device.
