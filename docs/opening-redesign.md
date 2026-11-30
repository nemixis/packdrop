# The opening — presentation layer

Status: **layer built, end-to-end flow NOT exercised.** Read the last section
before reviewing the screenshots.

## What this pass changes

`reveal.css`, loaded after the other layers, restyles the existing reveal flow.
Nothing in the engine moved: the same `openPack` path chooses the cards, the same
`#rs-card` element receives them, the same `#advance-btn` walks them, the same
summary renders.

### Tiering — the one genuinely new idea

Rarity already rides on the card element (`rarity-<key>`), so the reveal can
differ by tier instead of by glow colour:

| tier | rarities | treatment |
| --- | --- | --- |
| 1 | common, token | quick settle, no rays, neutral frame |
| 2 | uncommon | green frame, small burst, 380ms |
| 3 | rare | blue frame, rays at 50%, 430ms |
| 4 | doubleRare, mythic | violet/red frame, rays 80%, 500ms |
| 5 | ultraRare, illustrationRare, special, any foil | gold/teal frame, rays 80%, pulsing glow, 560ms |

Two presentation hooks were added where the card class is set:

```js
cardEl.dataset.rk   = s.foil ? 'foil' : String(s.rarity || 'common');
cardEl.closest('.rs-card-wrap').dataset.tier = …;   // 1..5
```

The wrapper carries the tier because the rays and the glow are **earlier
siblings** than the card — a `~` selector can never reach backwards, and `:has()`
would have been the only alternative.

### The rest

- The room is a stage: darker floor, halftone, a pool of light under the card.
- The card gets a real frame — 2px ink, 4px rarity accent, drop shadow — and a
  printed tier ribbon on its lower edge (`::after` + `data-rk`).
- The pack's seal is a wax stamp: red with a gold glyph and an inset gold ring.
- Progress is a row of ticks that fill gold, not a bar.
- The summary's strip is a hand-laid spread on dark stock, each pull rarity-edged,
  with the best card standing under a gold frame.
- Actions: `Next card` becomes the red slab, `Share` the quiet outline.
- `prefers-reduced-motion` removes the arrive animation and the glow pulse.

## What was verified

- `node tests/jscheck.js` green after the JS hook.
- The layer loads and applies: staged the reveal with the same DOM the engine
  produces (`#reveal-overlay.active`, `#rs-card.rarity-rare`, `#rs-wrap[data-tier]`)
  and confirmed the card frame, counter, tick row and button styling render.
- No horizontal overflow at 390.

## What was NOT verified — read this

**The real opening flow could not be exercised in this environment.** Tapping the
pack (`#pack-el` → `onPackTap`) does not start a reveal locally: opening is gated
behind the account/pack state and the `open_pack` round-trip, and there are no
credentials here. So:

- the tier hooks were added at the exact line the engine sets the card class, but
  they have not been seen firing in a live reveal;
- the summary restyle has not been seen with real pull data;
- the timing gaps between tiers (380–560ms) are guesses at pacing, not measured
  against a real pack.

Before this ships, someone with an account must run one booster at 390px and
confirm: the ribbon shows the right tier, rare pulls get rays while commons do
not, the tick row fills, and the summary strip renders every pull.
