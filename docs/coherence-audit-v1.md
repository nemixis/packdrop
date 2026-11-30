# V1 coherence audit — findings and fixes

Scope: the whole app as one product, after each screen had its own pass. Not a
redesign. Every claim below is a measurement or a DOM read, taken at 390 and
1440 unless stated.

## Method

Nine screens, eight tabs, 30 overlays. Swept every tab at 390×844 and 1440×900
reading: background, page padding, screen `scrollWidth` vs `clientWidth`,
title font/size/weight, interactive elements under 40 px on either axis, leaf
text under 10 px, and any element whose right edge crossed the viewport. Then
read the composition of each screen. Server-fed screens (exchange rows,
leaderboard rows, profile display case) were only judged in their guest/empty
state — no test account was used.

## Critical — broken or visibly unfinished

| # | Finding | Evidence | Fix |
| --- | --- | --- | --- |
| 1 | **Exchange's three tabs shipped empty.** The markup had three label-less `<button>`s and a render was supposed to fill them; on a guest paint they measured **28×17 with no text** — three bare ovals above the search row. | `.ex-tab` rect 28×17, `textContent: ''` | default labels in the markup + `exTabMarket/Mine/Activity` keys in both dictionaries |
| 2 | **Neither Binder tab was ever current.** `COL.tab` was initialised to `'collection'`, but the tabs are `binders`/`wishlist`, so `${COL.tab === d[0]}` never matched. | no `.on` in the DOM on first open | default `COL.tab = 'binders'` |
| 3 | **The reveal's flip rendered a mirrored card back** — `overflow:hidden` flattened `preserve-3d`, so the artwork never presented. | `overflow:visible` → art; `hidden` → reversed back | card left `overflow:visible`; faces keep their own clip (previous commit) |
| 4 | **The sleeve beat never played** — `.reveal-pack` is `opacity:0` until it owns `.active`, and nothing added it. | `reveal-pack` opacity 0 mid-open | shown in `openReveal`, retired when the card lands (previous commit) |
| 5 | **Profile's ledger labels were invisible** — 6.5 px at 48 % on a translucent band. | `.stat-chip .lbl` 6.5 px / `rgba(246,238,220,.48)` | 9 px, .66, and allowed to wrap |
| 6 | **Profile's title wrapped to three lines at 390** — `clamp(18px,4.6vw,24px)` inside a header row carrying three buttons. | `.binder-title` 165×3 lines | 19 px at phone, share control collapses to its icon, row pinned `nowrap` |
| 7 | **A red bar floated at the bottom of the leaderboard with nothing in it** — the pinned "you" strip rendered on a guest. | `.lb-me` 864→884, `textContent: ''`, red | hidden when it has no children |

## Important — components that still belonged to the old design system

Every screen had restyled its hero; none owned the shared furniture. Three
families were still pre-shop:

1. **Secondary tabs** — binders/dark translucent pills, leaderboard/gold slab,
   exchange/empty ovals, all 32 px tall. Now: one paper chip with an ink rule,
   cream + hard shadow when active, 36 px minimum.
2. **Fields** — the exchange showed a dark ink input next to a cream select in
   the same row. Now both are paper stock with an ink rule and a 40 px height.
3. **Empty states** — dashed 3 %-cream rectangles on ink ("NO BINDERS YET",
   "SIGN IN TO TRADE", "NOTHING HERE YET"), which made the two least-populated
   screens look like the old app. Now: a cream paper slip with an ink rule and
   a hard offset shadow, with descendant colours forced to the ink scale — the
   first attempt changed the background and left the copy cream, i.e. invisible.

Tap targets raised to a 40 px floor: `dl-claim-btn` (was 40×32), `lb-tab`
(54×32), `pp-share-btn` (69×30), `wb-open` (52×27).

## Critical — the last screen in the old palette

`#auth-screen` and the account nudge live outside `#app`, so no screen pass ever
touched them: navy-purple field, serif wordmark, gold-amber gradient button,
teal link. It is the only remaining full screen in the old design system, and
the `Sign up` control rendered as a ~30×30 filled box with clipped text. Both
now use the collector's-card grammar: cream stock card with an ink rule, mono
labels, one red slab, and the switch rendered as an underlined link.

## The sign-in wall (added after review)

Behind the sign-in card the surface is now a binder page drifting past: three
rows of sleeve pockets, alternating direction, carrying eight local Pokémon
scans and six MTG thumbnails from Scryfall's CDN, with empty pockets that state
what PackDrop is ("Open a booster / 5 cards · real drop odds", "Build your
binder", "Trade cards"). Built by `boot.js` (it needs nothing from the game
closure beyond the saved UI language, read-only) and animated in `chrome.css`
with one `translateX` keyframe per row — no JavaScript per frame.

- The rows travel **left to right**; the middle row runs the other way so the
  wall reads as one page moving past rather than three independent tickers.
- Two identical sequences per row and a `-50%` slide, so the loop has no seam.
- A radial veil (`.84` centre → transparent) keeps the cream card the subject.
- `prefers-reduced-motion: reduce` stops the drift and leaves the wall still.
- Cost: 14 unique images (~300 KB, lazy + `fetchpriority=low`), 32 pockets of
  DOM, transform-only animation with `will-change`.
- A dead image URL leaves its pocket empty, which is the same object the tips
  use — the wall degrades to "empty binder page", never to a hole.

## Deliberately not changed

- **The MAGIC / POKÉMON switcher** looked like a dark slab beside the cream
  shop, but it measures as the house panel — ink-2 `#1E1C26` track with a cream
  chip in an ink ring, the same grammar as the spec card. Left alone.
- Screen compositions, the collection album, the rewards counter, the reveal
  sequence: already coherent, and the brief is not another redesign.

## Round 2 — selection windows, customisation, public profile

The four most chrome-heavy surfaces were still the pre-shop "navy sheet": 18–20px
radius, `linear-gradient(#0d1120,#070a12)`, antique-gold labels, gold gradient
buttons. They now share the print grammar (cream stock, ink rule, mono kicker,
Dela title, paper chips/fields, one red slab):

- **Card picker (`#avatar-sheet`)** — the biggest one: a full searchable grid.
  Panel, chips (red when active), search field, count, card pockets and the
  selected state all restyled. Two layout defects fixed with it: the grid was
  three fixed 110px columns inside a 354px content box (third column clipped at
  the panel edge) and it ignored the sheet's 16px gutter, so cards sat 14px left
  of every label above them. Measured after: 3 × 102px, cardX = kickerX = 34.
- **Profile + binder customisation (`#cos-sheet`, `#bd-cos-sheet`)** — paper
  panel, mono row labels, swatches as 42px paper chips with a red selected ring,
  Done as the red slab. Rows whose catalogue has not filled them
  (`:has(.cos-sw-row:empty)`) are hidden instead of rendering as labelled voids.
- **Public profile (`#public-profile`)** — cream page, ink rules, red SHOWCASE
  eyebrow, Dela name, four-cell mono ledger, ink/paper tabs, card pockets, paper
  foot buttons. The owner's hero art faded under the bio (it ran straight
  through it at 390) and the stat grid broke 3 + 1 on a phone; both measured and
  fixed (4 × 89.5px, art masked at the copy edge).
- **Set / version pickers (`#scope-sheet`, `#ex-scope-sheet`, `#wish-sheet`)** —
  paper panel, ink mono rows, red left rule + ✓ on the active row, counts right.

### Critical: the set picker was unreachable

`#collection-screen` carries a transform from its entry animation, and **any**
transform — even `matrix(1,0,0,1,0,0)` — makes the element a containing block
for `position:fixed`. The set picker lived inside that screen, so it opened at
**y = 6287**, in the page flow, off-screen: the control could not be used. All
three pickers now live at body level (the same reason `#exp-sheet` lives at app
level), and measure `position:fixed` at `0,0` covering the viewport.

## Remaining known problems (not fixed this pass)

- Atelier station plates: active is still a gold slab, inactive a dark box; they
  are not part of the paper-chip family yet.
- The exchange's "trading unlocks after 20 packs" gate is still a dashed ink
  strip.
- ATELIER's "VARNISH" currency tag and the leaderboard's top-right pill both
  render as small empty-looking plates on a guest.
- Profile ledger labels now wrap to two lines at 390 ("PACKS / OPENED"); the
  copy could be shortened instead.
- Guest/empty state only: no account was seeded, so exchange rows, leaderboard
  rows and the profile display case were not judged with data.

## Release check (local vs live)

Compared `feature/booster-opening` against `origin/main`, which is byte-identical
to the deployed `index.html` (sha256 match), so main really is what players run.

| check | live (main) | local | missing |
| --- | --- | --- | --- |
| element ids | 440 | 463 | **0** |
| function declarations | 738 | 767 | **0** |
| `window.__pd*` dev hooks | 42 | 45 | **0** |
| i18n keys | 107 used | 109 used | 1 renamed (`addToBinder` → `addToCollectionBtn`, intentional) |

Gameplay code is byte-identical between the two builds: `generatePack`,
`acquirePull`, `addToCollection`, `rarityRank`, `measureOdds`, `packOpenCost`,
`recycleDuplicates`, `claimLevelReward`, `generateMepPlayBooster`,
`renderPackVisual`, `finishReveal`. `showSummary` differs only in the CTA label.

Plumbing: 11 stylesheets linked, all 11 in `sw.js` `SHELL`, `VERSION` bumped.
No duplicate ids introduced (the one duplicate, `di-price-badge`, exists in live
too — it is a template id).

### The regression this check caught

Moving the three `position:fixed` pickers to the END of `<body>` put them after
the inline app script, and that script dereferences their ids at evaluation time
(`$('#ss-list').addEventListener(...)`). It threw on the first null, aborted, and
never reached `let customBinders` at line 21055 — so every save after that failed
with `Cannot access 'customBinders' before initialization`, and a reveal opened
but could never be committed. They now sit immediately BEFORE the app script
(still outside every screen, so no transformed ancestor traps `position:fixed`).

**Rule for this file: any markup the app script dereferences at evaluation time
must load before that script.** Moving a block later in the document is a
behaviour change, not a cosmetic one.

### Still not verified

Account-gated paths: `claim_pack` open, exchange listing/buy, a real public
profile payload, binder cosmetic purchase. The reveal's face-up flip still waits
on an `animationend` — a backgrounded tab can leave the card face-down
(pre-existing, unchanged). Haptics and audio need a device.
