# Binders 2.0 — "The Collector's Room"

Branch: `binder2`. Builds on `docs/binder-redesign.md` (the album itself, unchanged).

## The idea

The Binder screen was one surface: a shelf, then a book. It is now a small room with three
connected surfaces, and cards physically travel between them.

| | Drawer | Sorting desk | Binder |
| --- | --- | --- | --- |
| Object | a wooden drawer with a felt mouth | a workbench with four paper trays | the album |
| Holds | everything you own that is not placed | an arrangement you build by hand | what you show |
| Question | what do I have? | how do I want it organised? | what does it look like? |

The drawer sits under the album on a phone and to its left on a wide screen; the desk sits
between them. Nothing is a tab — all three are on screen and cards move between them.

## The one rule everything rests on

`collection` remains the only truth about ownership. A **location** is just an ordered list of
collection keys:

- album → `customBinders[id].cardIds`
- desk → `profile.desk.trays[0..3]`
- drawer → **derived**: every owned copy, minus the copies of that key already in the open album
  or on the desk

`pdFreeCopies(key) = owned(key) − inBinder(key) − onDesk(key)`, clamped at zero.

So no interaction can create or destroy a card. Moving one only changes which list holds it, and
"back to the drawer" means "in no list". Removing from a pocket cannot lose ownership, because
ownership was never in the pocket to begin with.

**Copies.** A key may appear in `cardIds` more than once, up to the number owned, so two copies of
one print can fill two pockets independently. Both writers enforce it: the drawer will not start a
drag on a key with no free copy (`is-stowed`), and the list picker refuses the same.

**Reconciling.** A key the player no longer owns (sold on the Exchange) must not keep a tray or a
pocket occupied. `pdReconcileDesk()` / `pdReconcileBinder()` prune on open — but only when
`pdCollectionReady()` is true. An empty `collection` means *the save has not loaded*, not *the
player owns nothing*; pruning then would erase the arrangement.

## One pick-up-and-place system

`pdDrag` + `pdCommit()` handle every move in the room: drawer → pocket, drawer → tray, pocket →
tray, tray → tray, tray → drawer, pocket → pocket, pocket → drawer. There is exactly one writer
(`pdCommit`), so the save and the three surfaces can never disagree.

| | mouse | touch |
| --- | --- | --- |
| pick up | move 8px | hold 220ms (so a swipe still scrolls) |
| move | pointer tracking, ghost on one transform | same |
| drop | release over a target | release over a target |
| **no drag at all** | click card → click target | tap card → tap target |

Tap-to-place is not a fallback bolted on: it is the same model (`pdRoom.hand`), and on a phone
picking a card out of the drawer scrolls the album into view, because the two live ~700px apart.

Valid targets light up (`is-pd-over`); invalid ones do not. `Escape` drops whatever is in hand.

## What is new on screen

- **Drawer**: wood frame, brass pull handle (open/close, remembered per session), felt-lined mouth,
  cards lying at slight angles, `×N` copy badges, a tape strip reading `IN ALBUM` on cards whose
  every copy is placed. Search, rarity/set chips, an "only cards still in the drawer" switch and a
  four-way sort (Name → Rarity → Set → Recent). Rendered in pages of 36 and appended on scroll, so
  a 2,000-card drawer still opens instantly.
- **Desk**: four trays with editable labels (tap the label, type, Enter). Drop cards in, drag them
  between trays, `↩` empties a tray back to the drawer. `Tidy` sorts what is already on the desk
  (by set / rarity / name) with a one-level **Undo** — and it never runs on its own.
- **Album**: unchanged pages, unchanged ids. New: the page turn finally has an animation (the
  `flip-next` / `flip-prev` classes existed and did nothing), and a landed card gets a settle beat.

Sound: `sfxPick`, `sfxDrop`, `sfxSleeve`, `sfxNo`, `sfxPage` — the existing `tone()` synth, gated by
the same `soundEnabled` preference. Reduced motion is respected (`prefers-reduced-motion`).

## Preserved

Every id and handler from v1: `#binders-list`, `.binder-row[data-id]`, `#new-binder-btn`, the
Binders/Wishlist tabs, `#binder-detail-overlay`, `#bd-back`, `#bd-visibility-btn`, `#bd-share-btn`
(PNG export), `#bd-cos-btn`, `#bd-menu-btn`, `#bd-removebar` + remove mode, `#bd-hero`,
`#bd-grid` / `#bd-grid-b`, `#bd-nav`, cover + theme cosmetics, the empty-binder state, and the
list picker (`openPicker`), which still opens from an empty pocket.

`#bd-edit-btn` changed meaning: it used to open the picker, it now pulls the drawer (one word:
`Drawer` / `Tiroir`). The picker is still reachable — tapping an empty pocket.

## Measured

| width | layout | drawer | desk | album |
| --- | --- | --- | --- | --- |
| 390 | one column: album, desk (2×2), drawer | 4 cols, 51px cards | 2×2 trays | single page 3×3 |
| 1000 | one column, spread album | full width | 2×2 trays | two pages |
| 1440 | three columns 242 / 420 / 580 | 3 cols, 74px cards | 4 stacked trays | two pages |

The room starts at y=187 and ends at y≈870 in a 950px viewport at 1440: no page scroll on desktop.

## Gotchas found while building

- **Desktop overrides belong at the end of `binder.css`.** The file is written base-first; a
  `@media (min-width:1100px)` block placed next to its subject loses to the base rule that follows
  it (a media query adds no specificity). The tray column count silently stayed at 2 until the
  override moved to the end of the file.
- **A sticky dock inside the album column pins to that column, not the screen.** Under 1100px the
  dock is `position:static` or it floats in the middle of the room, over the desk.
- **The drawer's height must be `calc(100vh - N)` on desktop**, not `vh`-fraction: the bottom lip
  scrolling off-screen makes the drawer read as a cut-off panel.
- `?dev=1` does not stop a worker registered by an earlier load from serving the old CSS. Unregister
  and delete caches *before* the navigation you measure.
