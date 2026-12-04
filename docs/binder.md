# Binders

A binder is a **list of cards you own**, shown on pages of nine pockets. That is the whole
system. There is no drawer to fill, no sorting desk to arrange, no card in hand, no drag.

## The screen

- **Shelf** — every binder as a cover (its rarest card is the face), plus `+ New binder`.
- **Binder** — the album: two pages of nine pockets on a wide screen, one on a phone; the
  figures strip (cards · value · rarest); the pager; and one **Add cards** button. `⋯` holds
  rename, remove cards, public/private, share and delete.
- **Add cards** — the collection, with this binder's cards ticked. Tap a card to add it, tap it
  again to remove it. Search, filter by set or rarity, `Done` returns to the page.

## Data

`customBinders[id] = { name, cardIds: [], isPublic, cover, theme }`. `cardIds` is a flat list of
collection keys in the order the cards were added; pages are a view of it (nine per page, one
spare page kept open). Two copies of a print occupy two pockets — the picker refuses to put more
copies in the album than the player owns.

Absent from a save, everything still works: `desk` in an older save is ignored, and ids the
collection no longer holds are dropped when the binder opens (`pdReconcileLegacy`).

## Not here any more

The "collector's room" (drawer, freeform desk, hand, drag-and-drop, filing by order, the
Bindarr-style dark skin) shipped and then came out at the author's request: it was more system
than the job needed. If it comes back, the pieces are in the git history at `binder 2.0` and
`binder: the album wears the binder skin`.
