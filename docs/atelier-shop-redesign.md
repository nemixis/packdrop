# Atelier — "the workshop"

Phase 6 of the visual redesign. The Atelier is the personalisation store (the
grading mini-game is parked — see `atelier-standby.md`), so this pass changed how
the store is *presented*, not what it sells or what it costs.

## Why it looks like this

Every other room in the game is a place: the shop front, the album, the shelf,
the market. The Atelier is where the finishing work happens, so it is built as a
**bench in a back room**:

- **Pegboard** behind everything — the halftone grid at 7% over warm ink, lit
  from above by an amber wash.
- **The bench** — a cream board with the mascot standing at its left edge and the
  station's lead line beside it, sitting on a brass shelf shadow.
- **Two stations**, not tabs: `STATION 01 / PROFILE` and `STATION 02 / BINDERS`
  are plates hung on the wall. The active one is gold, the other is a dark
  outline.
- **Specimens** — every catalogue item is pinned to the bench: a board, a brass
  pin, the sample (swatch, ring colour, name type) clipped inside, then the name,
  the blurb and a hand-written price.

That is the whole visual argument: you are standing at a bench choosing
materials, not scrolling a product grid.

## Structure

| band | what it is |
| --- | --- |
| sign | `ATELIER アトリエ` kicker, `THE ATELIER`, the station in scope as a gold chip, the balance on a brass-ringed ticket |
| bench | mascot + the station lead (still `#shop-lead`, still written by `renderShop()`) |
| stations | Profile / Binders plates, class-toggled exactly as before |
| shelves | one section per slot (Frames, Banners, Name colour, Covers, Shelves) with a painted rule and an item count |
| specimens | 2 / 3 / 4 / 5 across |
| states | `Worn` is a red stamp pressed on the card; `Owned` is an ink outline; unaffordable `Buy` is muted |

## What changed in the markup

- `header.binder-head` → `header.at-head` with a kicker, the title, the scope chip
  and the wallet ticket. `#shop-scope` and `#shop-bal` keep their ids.
- `#shop-lead` moved inside `.at-bench`, beside the mascot.
- The two `.at-tab` buttons gained `Station 01/02` labels and a two-line body;
  the toggle is still `classList.toggle('is-on')` in the existing handler.
- `renderShop()`'s card template: the swatch is wrapped in `.at-plate` with a
  `.at-pin`, the body in `.at-body`, the price glyph moved into a mono span
  (the display face has no `◈`), and the group heading carries a count.
- `data-shop-buy` wiring, `shopOwned`, `cosmeticsEquipped`, `buyCosmetic()` and
  the `cosmetic_buy` RPC are untouched.

## The Mint

Not touched, not implied. The station pattern (a plate + a bench) is the seam a
future third station would slot into — that is the only concession made to it.

## Preserved

- `shopCat` shape, `shopKind`, `renderShop()`, `buyCosmetic()`, `applyCosmetics()`
- `#shop-grid`, `#shop-tabs`, `#shop-bal`, `#shop-scope`, `#shop-lead`, `#shop-empty`
- every `at-*` class the CSS and JS already shared
- prices, owned/equipped logic and the profile/binder cosmetic payloads

## New, presentation only

- `window.__pdAtelier` debug hook (`seed` / `read`) — the catalogue is
  server-side, so a design pass needs a way to put specimens on the bench.

## Sizing

360–519 px: bench 54 px mascot, 2 columns, blurbs hidden (name + price + action
carry the card). 620–999: 3 columns. 1000+: 4 columns, station plates shrink to
300 px signs. 1320+: 5 columns. `scrollWidth === clientWidth` verified at
360 / 390 / 430 / 768 / 900 / 1440.
