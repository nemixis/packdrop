# Binders 2.0 — "The Collector's Room" (interaction pass)

Branch: `binder2-ux`. Supersedes the first pass on `main`. The visual identity — cream paper,
warm wood, deep red, gold, the nine-pocket page — is unchanged. What changed is how it behaves,
and that it behaves differently on a desk than on a phone.

## The diagnosis (measured, before any change)

| width | layout before | page | pocket | drawer card |
| --- | --- | --- | --- | --- |
| 360 | 1 column, 1198px room in a 635px viewport | 332 | 94×126 | 56×77 |
| 390 | 1 column, 1268px room | 362 | 104×141 | 51×70 |
| 768 | 1 column, a 430px page inside a 740px column | 430 | 123×167 | 58×80 |
| 1024 | 1 column, 1335px room in a 655px viewport | 413 | 116×158 | 59×81 |
| 1440 | 3 columns 242/443/587 | 287 | **74×99** | 61×83 |

Five findings:

1. **The album was smallest on the biggest screen.** At 1440 the pocket was 74px — smaller than on a
   390px phone (104px). The drawer and desk columns took 53% of the width, so the "central visual
   attraction" was the smallest thing in the room.
2. **1024px had no layout of its own.** It fell into the phone column: no bench, a 1335px room in a
   655px viewport, two screens of scrolling. A laptop got the worst of both.
3. **A phone was a long page, not a binder.** 1198–1363px of room in a 635–827px viewport, with the
   drawer at the very bottom. Placing a card meant scroll down → pick → scroll up (the first pass
   papered over it by auto-scrolling the album into view — a workaround, not a design).
4. **The desk was four rigid trays.** Sorting is spatial; trays made it a form. It also ate 443px of
   desktop width to show two cards per tray.
5. **Drag was the only way to move a card on a touch screen**, had no page carry, no cancel, no
   recovery when you dropped in the wrong place, and showed no targets until the pointer was over one.

## What the references gave

- **CardNest** — "hold a card at the edge to carry it across": edge-hold page carry. Tap a card to
  add it. The page is the object, the search list is a tool beside it.
- **Bindarr** — an explicit *unsorted* pile as a first-class state ("24 unique · 6 unsorted"), and
  storage locations rather than a single inventory list.
- **CRKBRD** — freeform placement, "organize all", one z-order, drag the surface.
- **DigiBinder** — 3×3 / 18 per spread, swap or shift, undo history.
- **Sortie** — the settle: objects have weight and arrive somewhere.

## The two layouts

One state, two arrangements. Nothing is duplicated: the same `pdCommit` writes both.

### Wide (≥1200px) — the desk
`drawer 232 | desk 1fr | album 1.5fr`, with the drawer collapsible to a 56px rail (vertical label,
count, brass pull) so the album can take the whole width when you are just looking.

At 1440 the pockets are now 89×120 (was 74×99); with the drawer collapsed the pages are 399px wide.
The bench stretches to the height of the drawer, so it reads as a surface rather than a panel that
ran out.

### Narrow (<1200px) — the binder
The album owns the screen: header, one-line stats, a page that fits, and a dock with the pager. The
bench is a **bottom sheet** with two segments (Drawer / Sorting desk). It is fully hidden when
closed and slides up over the album — and the dock's own button opens it, so there is exactly one
bottom bar at rest, not two stacked ones.

Measured after: 360 → 332×439 page, dock on screen; 390 → 362×479, dock on screen; 430 and 768 fit
with no scroll; 1024 → 413×558 spread with a sticky pager (a 655px viewport cannot hold a nine-pocket
page plus chrome, so the pager pins rather than hiding under the fold).

## The interaction model

One object, `PD`, one mode: **idle → armed → drag**, and **hand**. Every transition goes through
`pdSetMode`, so the UI cannot show a state the logic is not in.

| intent | pointer | touch | keyboard |
| --- | --- | --- | --- |
| pick up | move 8px | hold 220ms (a swipe still scrolls) | Enter / Space on a card |
| carry | ghost follows, tilt from velocity | same | — |
| carry to another page | hold at the book's edge 560ms | same | — |
| place | release on a pocket / the desk / the drawer | same | activate the target |
| place without dragging | click card → click target | **tap card → tap target** | same |
| cancel | Escape, or drop on nothing | same | Escape |

- **In hand mode every empty pocket lights up at once** (`is-pd-target`, gold dashed + pulse), the
  sheet closes so those pockets are actually on screen, and the dock is replaced by a bar showing the
  card you are holding with an explicit ×.
- **A refused drop goes home visibly**: the ghost animates back to the card's rect and fades, then a
  low tone. Never a silent nothing.
- **Touch drag from the sheet closes the sheet** the moment the drag starts, or every drop would land
  on the sheet itself (found by testing, not by reading).
- **Undo**: every placement snapshots the two lists (ids and positions) before writing. `Ctrl/Cmd+Z`
  or the desk menu's Undo. 24 deep. A mis-drop is a non-event.
- Duplicated events are ignored by signature (same card → same target within 140ms); two legitimate
  quick placements both land.

## The freeform desk

`desk = { cards: [{ k, x, y, z }] }` — x/y are fractions of the surface, so an arrangement survives a
resize, a rotation, and the desktop↔sheet switch. Drop anywhere to place, drag to move, z-order rises
with each placement. `Tidy` is opt-in and undoable: **Neat grid**, **By set**, **By rarity** — the
last two start a new column when the group changes, so grouping is visible, not just an order.

Migration: the first pass stored four trays; on load they are flattened onto the surface in a tidy
grid. No card is lost.

## Ownership (unchanged, and the reason none of this can corrupt a save)

`collection` is the only truth. A location is a list of collection keys — `cardIds` for the album,
`desk.cards` for the bench — and the drawer is **derived**: owned minus placed. A move cannot
duplicate or destroy a card; "back to the drawer" means "in no list". Copies may fill separate
pockets up to the number owned (verified: owned 3 → 3 placed, 4th refused).

Reconcilers prune keys the player no longer owns (sold on the Exchange), guarded by
`pdCollectionReady()`: an empty `collection` means the save has not loaded, not that the player owns
nothing.

## Verified by driving the real UI

Drag drawer→pocket, desk→pocket, pocket→tray, tray→drawer, pocket→pocket; edge-hold carry across a
page then drop; invalid drop springs back; tap-to-place; touch hold-drag; sheet open/close from the
pager button, the grab and the segments; search, filters, sort, paging (36 → 60 tiles on scroll);
tidy + undo; duplicate cap; empty collection; reload persistence of album order *and* desk
positions; no console errors; 360/390/430/768/1024/1440 with no horizontal overflow.

## Filing — the binder has an order

Hand placement is the editing gesture, not the filing one: nobody slides 180 cards into
pockets one at a time. A binder now carries an **order** (`b.order`) and the dock carries a
**File** button — the model Bindarr's storage uses (a container has a sort order, and a
"Sort & File" that applies it):

| order | what fills the pockets |
| --- | --- |
| Set & number | expansion, then collector number (the way a set binder is filed) |
| Rarity | rarest first, then set & number |
| Value | market price, highest first, then set & number |
| Name | A–Z |

Two actions, one press each:

- **Sort this binder** — reorders what is already in the album. Never adds, never removes.
- **Fill from drawer** — the album plus every *free* copy in the drawer, filed together.
  Free means "owned minus every copy already in this binder or on the desk" (`pdFreeCopies`),
  so a duplicate print arrives as a second copy in a second pocket and nothing is counted
  twice. Cards on the sorting desk are left where they are: the desk is work in progress.

Both write the same flat `cardIds`, so a filed album stays hand-editable afterwards. Both
push one undo snapshot (`Ctrl/Cmd+Z` restores the previous order exactly), and the binder
remembers the order for next time. A button that cannot act is disabled rather than toasting
after the press: `Fill` at zero loose copies, `Sort` under two cards.

Verified by driving the real UI (30-card account): fill 27 + 3 → 30 in number order with the
drawer going 3 → 0; rarity sort puts every `rk-pikachuRare` pocket before `specialIllustrationRare`
and `illustrationRare`; `Ctrl+Z` restores the previous id order exactly; the popover fits at
390px and at 1440px.

## The dock on a phone

The album and its bar are one column under 1200px, and the bar was `position:sticky` — which
pinned it 29px over the last row of pockets at 390px (measured: page bottom 703, dock top 674).
The column already fits the viewport, so under 1200px the bar is now static and sits under the
page; all nine pockets are visible again.

## The drawer: tools, filters, and a hand

**The filter strip became a panel.** Four controls used to share one 30px line under the
search — 7.5px chips for rarity and "sets" that were really the card's *role* in its set
(main / bonus / commander / extras), which never answered "where is my Paldea Evolved?".
Now:

- **Set** is the expansion. Every set the drawer holds gets a row with its count and a tick,
  scrollable once there are more than a handful; "All sets" leads.
- **Rarity** is a two-column chip grid with counts, 30px tall.
- The **Filters** button carries a gold badge with the number of filters biting, and the panel
  has Clear / "N cards" — the count you are about to see, not a guess.
- The drawer column is **276px** on a wide screen (was 232) and the tiles went from two columns
  of 89px to three of 71px: more cards in view, less scanning.

**A card you pick up is a card you can put down anywhere.** Two things were wrong:

1. Tapping **Drawer** (or File, or the pager) while holding a card threw it away — the room's
   click handler treated every non-sheet tap as "put it down". A control is not a drop surface.
2. On a phone the desk lives behind the sheet, so "pick a card, then put it on the desk" meant
   reopening the sheet, which lost the card. The hand chip now carries a **Desk** button: it
   places the card in the next free slot and, on a phone, opens the desk so you see it land.

**The drawer steps back while you carry.** Picking a card up (or starting a drag) on a wide
screen collapses the drawer to its 56px rail so the desk and album take the width; putting the
card down brings it back. It is `pdDrawerPeek`, separate from the player's own collapsed
preference, so an explicit Drawer press still wins.

**The card in the air has weight.** The ghost is 1.18× the pocket card and eases toward the
pointer on one rAF loop (`pdGhostStep`) instead of teleporting with every mouse sample; its tilt
is the card's own horizontal velocity (±9°), and it lifts from 0.86 to 1 over ~11 frames.
The drop target is still read from the pointer, so the eased card and the drop agree.

Fixed while in there: the collapsed-rail `.pd-kicker` rule matched the desk's kicker as well
(both surfaces wear the class), so "SORTING DESK" rendered vertically whenever the drawer was
a rail.

## The page itself

The album now wears the language of a storage binder, taken from the reference app
(Bindarr's storage page) and its measured values: `#0A0F1D` ground, pages `#0E1626`,
pockets `rgba(255,255,255,.05)` behind a single hairline edge, and small crisp type.

- **Every page has a strip**: muted gold bar, `Page 01` left, `9 / 9` right (the count turns
  gold when the page is full). It replaces the red corner tab and the bottom caption.
- **Every filled pocket is labelled**: the card's name, then its set code and collector number
  (`CEL · 004`). That single change is what makes the page read as a collection instead of a
  grid of art; two lines at desktop, one line under 1200px so the page still ends above the dock.
- **Pockets are sleeves**: a 3px inset around the art, 6px radius, no shadow, no paper grain.
  Empty pockets are wells with a dashed hairline and their slot number, not holes.
- **The controls moved above the book** on a wide screen — figures strip, then pager + Drawer +
  File, then the pages — so they can never cover a pocket. A phone keeps them under the page.
- The mascot is hidden inside the room; the room's drawer, desk, file menu and filter panel are
  re-skinned to the same slate panels so the screen reads as one object.
- Art loads eagerly in the album (`loading="eager"`): lazy loading left pockets blank for seconds
  after a page turn, which reads as a bug.

Two bugs fixed on the way: `display:flex` on `.bd-page` outranked the UA `[hidden]` rule, so page 2
rendered *under* page 1 on a phone; and the floating feedback pencil sat exactly on the dock's
File button, so it is hidden while the binder is open.

The skin is one block at the end of `binder.css` (§10). Deleting it returns the album to the
paper-and-brass look without touching behaviour.

## Known limitations

- **1024×768** (a 655px-tall viewport) cannot show a nine-pocket page and its chrome at once: the
  pager sits below the page and the album scrolls to reach it.
- The album still has no "swap" gesture — dropping on an occupied pocket inserts (shifts), which is
  what a binder does; swapping would need its own affordance.
- Undo covers placements only, not renames or deletions.
- Multi-select on the desk (CRKBRD's Ctrl+click) was not implemented: nothing in the binder needs it.
- A card dragged out of the sheet leaves the sheet closed even if the drop is refused.
- Filing is whole-binder only: there is no "file into this page" or "file the rest", no lock,
  and the page is fixed at nine pockets (Bindarr allows up to twelve per page).
