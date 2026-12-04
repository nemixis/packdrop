# Binders — "The Personal Album" (redesign v1)

Branch: `feature/binder-album` (on top of `feature/collection-album`). Visual + interaction
pass only. Data model untouched: `customBinders[id] = { name, cardIds[], isPublic, cover, theme }`.

## The distinction

| | Collection | Binder |
| --- | --- | --- |
| Question it answers | what do I own, what am I missing? | what do I want to show? |
| Object | the catalogue (a wall of every card) | the album (a shelf of books you open) |
| Structure | one scrollable page of pockets | pages you turn, nine pockets each |
| Editing | filters, search, sort | place, move, remove |

## Concept

The shelf is a row of **physical binders**: dark board, a spine with three binding studs, the
rarest card showing through the front window, a printed title label at the foot, page count and
value under it. An empty binder shows a card-shaped hole instead of a black rectangle.

Opening one shows a **page** — a two-page spread on desktop (rings meeting at the spine, a tab
at each outer corner, page numbers printed at the foot, a strip of washi tape holding page one
in) and a single page on a phone. Nine pockets per page, filled left to right, with the next
page always left open so the last page has somewhere to put a card.

Cards live in **cream sleeves** with an ink frame, a slot number and a rarity tab; rare prints
get a gold rule, chase prints a red one. Empty pockets are dashed invitations with a `+` —
tapping one opens the picker.

## How placement works (no second source of truth)

`b.cardIds` is a flat, ordered list. Pages are a **view** of it: page *n* is
`cardIds.slice(n*9, n*9+9)`. Moving a card is a splice in that list — so a card can never be
duplicated by a placement, never lost, and the order the player sets is what is saved.

- drag a card onto another pocket (mouse: drag; touch: hold ~240 ms, then drag)
- the drop target is the pocket under the pointer; a card dropped on an empty pocket moves to the end
- drags are ignored in remove mode, and a quick horizontal swipe on the page flips it instead
- removal keeps its existing mode (menu → Remove cards → tap a card)
- every placement/reorder/removal goes through `saveCustomBinders()`

## Preserved

`#binders-list` + `.binder-row[data-id]` clicks, `#new-binder-btn`, the Binders/Wishlist tabs,
`#binder-detail-overlay`, `#bd-back`, `#bd-visibility-btn`, `#bd-share-btn` (PNG export),
`#bd-cos-btn`, `#bd-menu-btn` (rename / remove / public / share / delete), `#bd-removebar`,
`#bd-hero` stats, cover + theme cosmetics, and the empty-binder state.
`#bd-edit-btn` opened the picker here; in Binders 2.0 (`docs/binder-room.md`) it pulls the drawer,
and the picker opens from an empty pocket.

## Measured

| width | shelf columns | spread | page width | pockets | overflow |
| --- | --- | --- | --- | --- | --- |
| 360 | 2 | single | 332 | 3×3 | none |
| 390 | 2 | single | 362 | 3×3 | none |
| 430 | 2 | single | 402 | 3×3 | none |
| 768 | 4 | spread | 463 | 3×3 ×2 | none (app cap lifted to 940) |
| 1024 | 4 | spread | 463 | 3×3 ×2 | none |
| 1440 | 4+ | spread | 453 | 3×3 ×2 | none |

Chrome: header 38, stats strip 55, dock 60 (sticky), page 632 on desktop; the whole spread sits
above the dock at 900 tall.

## Known gaps

- Only sets already loaded appear as card art; a card with no scan falls back to the sleeve.
- The shelf does not yet use the binder's cover cosmetic (deliberate: the cosmetic dresses the
  inside of the binder — see the earlier design note in `index.html`).
- Touch drag was verified with synthetic pointer events; a real-device pass is still worth doing.
