# Profile — "the collector's card"

Phase 7 of the visual redesign. Presentation only: the renderers, the save and
the progression maths are untouched.

## The idea

A collector's identity is a laminated card and a shelf of what they've found.
So the screen is built from two objects, not from a stack of stat panels:

**The ID card.** Cream stock, red spine, a punched hole where the lanyard goes.
The avatar is a framed portrait on the left, the name is set in the display face
and may wrap to two lines (the base sheet clipped it to one), the level is a red
stamp pressed under the name at a slight angle, XP is a printed rule with tick
marks rather than a progress bar, and the wallet is a ledger on the right,
separated by a dashed rule.

**The display case.** Five cards off the shelf, under a `ON THE SHELF` label with
the total count on the far right. Ranked — foil first, then rarity, then depth —
from `collection`, so nothing new is tracked and an old save shows its case
immediately. A card in the case opens the same detail sheet as everywhere else.

## What changed

| piece | before | after |
| --- | --- | --- |
| header | title + share + gear + injected Customise `.btn` | same three tools, sized alike; the injected button had been landing as a full-width cream CTA |
| hero | dark gradient panel, background art | cream ID card, red spine, punch hole, stamp, printed XP rule, ledger |
| stats | four `.stat-chip` boxes | one ruled ledger band, hairline dividers |
| showcase | — | `#pf-case`, five miniatures |
| panels | dark rounded cards | ink-ruled panels under a mono section label with a rule |

## The grid trap (worth knowing)

At ≥900 the base sheet turns `#profile-screen.active` into a 2-column grid and
places children by column. A new full-width section between the hero and the
stats row was resolved into the *same* cell as the hero, so the case painted over
the card. Fix: the hero and the case now live inside `.pf-idwrap`, one grid item
that is a plain flex column — two blocks inside it can never collide, at any
width. `#pf-case` keeps `grid-column:1 / -1` only as a fallback for the ≤899
single-column pass.

## Preserved

`renderProfileScreen()`, `renderProfileAvatar()`, `renderDeepStats()`,
`applyCosmetics()`, `ensureCosButton()`, every `ls-*` / `pf-*` id and the whole
save shape. No statistic, level, XP requirement or cosmetic was added or changed.

## New, presentation only

- `renderProfileCase()` + `#pf-case` + the `[data-pfcase]` click listener
- `.pf-idwrap` wrapper

## Sizing

360–519: one column, hero stacks (identity → XP → ledger), case is five
miniatures across the card width. 700–899: hero splits into identity | ledger.
900+: the base layout takes over (identity left, wallet right) with the case
spanning beneath. `scrollWidth === clientWidth` at 360 / 390 / 430 / 768 / 1440.
