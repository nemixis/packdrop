# Changelog

Notable changes to PackDrop. Dates are commit dates, not release dates.

## Unreleased — playtest build

### Added
- **Binders file themselves.** A binder now carries an order — **Set & number**, **Rarity**,
  **Value** or **Name** — and the dock has a **File** button with two actions: *Sort this binder*
  reorders what is already in the album, *Fill from drawer* also takes every loose copy and files
  them together. The order is remembered per binder, one press is one undo (`Ctrl/Cmd+Z`), and the
  flat `cardIds` list is untouched, so a filed album stays hand-editable. Duplicates file as
  separate copies in separate pockets; cards left on the sorting desk are not touched. (Bindarr's
  storage model, which is what was missing: you could only place cards by hand.)
- **Binders 2.0 — the collector's room.** The Binder screen is now three connected
  surfaces with cards physically moving between them. A **drawer** (wood, brass pull,
  felt mouth, cards lying at slight angles) holds everything you own, browsable by
  search, rarity, set and sort. A **sorting desk** gives you four paper trays you
  label yourself and fill by hand, with an opt-in `Tidy` and a one-level Undo. The
  **album** is unchanged. One pick-up-and-place system serves every move
  (drawer ↔ desk ↔ pocket, pocket → pocket), with a tap-to-place fallback that is the
  same model rather than a bolted-on path. Ownership is untouched: a location is only a
  list of collection keys and the drawer is derived from what is left over, so a move can
  neither duplicate nor lose a card — and two copies of one print can fill two pockets.
  New page-turn animation, card settle, optional handling sounds, reduced-motion support.
  Details: `docs/binder-room.md`.

### Changed
- **The album looks like a binder now.** Pages are dark sheets with a muted gold strip (`Page 01`
  left, `9 / 9` right), pockets are translucent wells with a hairline edge, and **every filled
  pocket carries the card's name, set and number** — the thing that makes a page read as a
  collection. Controls moved above the book on a wide screen so they can never cover a pocket.
  Reference: Bindarr's storage page, matching its measured palette and density. The skin is a
  single block at the end of `binder.css` and can be deleted without touching behaviour.
- **The drawer grew tools instead of a chip strip.** Filters is a real panel: a **set list** by
  expansion with counts (the old "sets" were main/bonus/commander/extras, not sets at all), a
  two-column rarity grid, an active-filter badge, Clear and a live "N cards". The column is 276px
  on a wide screen and shows three tiles across instead of two.
- **Picking a card no longer loses it, and the desk is one tap away.** Tapping Drawer / File / the
  pager while holding a card used to throw it away; the hand chip now carries **Desk**, which places
  the card on the sorting desk (opening it first on a phone). On a wide screen the drawer steps back
  to its rail while a card is carried or dragged, then returns.
- **The dragged card has weight.** One rAF loop eases the ghost toward the pointer, tilts it by its
  own velocity (±9°) and lifts it 1.18× the pocket size — it reads as a card in the air rather than
  a sticker on the cursor.
- **Binder dock on a phone.** Under 1200px the dock was sticky and pinned itself 29px over the
  last row of pockets at 390px; it now sits under the page, so all nine pockets are visible.
- **Binders 2.0 — interaction pass.** The room now has two layouts over one state. On a wide
  screen the album gets the width (pockets 89px at 1440, up from 74px — the album used to be
  smaller than on a phone) and the drawer collapses to a rail; under 1200px the album owns the
  screen and the bench becomes a bottom sheet. The four rigid trays are now a freeform desk with
  fraction-based positions that survive a resize. Dragging has edge-hold page carry, a visible
  spring-back when a drop is refused, and one state machine behind every move; a card in hand
  lights every empty pocket at once. Placements are undoable (`Ctrl/Cmd+Z`). Tap-to-place is the
  primary touch path, not a fallback. Same data model, same ownership rules: nothing can be
  duplicated or lost by a move.

- **Profile 2.0 — three surfaces, one card.** My Profile is the collector's
  card opened out (identity, one completion dial, a badge trophy strip, a
  5-card shelf); Profile Studio is a workshop where the card sits on a press bed
  beside its trays (banner, frame, avatar, title, featured cards, bio) with an
  explicit Save / Cancel and a live proof that *is* the public page; the Public
  Profile is a standalone `#p/<uuid>` page that opens for a signed-out stranger
  with no account gate. The public card and the studio preview are ONE renderer
  (`pubCardHtml`) fed different data, so they cannot drift. Account verbs moved
  off the showcase into an account sheet; collector titles are earned by level
  (nothing to buy).

- **The shared card shows what the player paid for.** `public_profile` now
  returns equipped cosmetics with their payloads, the collector title, per-set
  owned/total completion and awarded badge ids; a frame or banner bought in the
  Atelier renders on a stranger's screen instead of nothing. An explicit
  `visibility.isPublic:false` makes the RPC answer `{hidden:true}` — no name, no
  id — and absent still means public, so every link already shared keeps working.

- Guest customisation survives a reload: theme, banner, bio and featured cards
  now travel in the local save (`showcase`), not only in `profiles.showcase`.

### Fixed
- The profile avatar painted as an empty ink box: the portrait-window rule sets
  `background:` as a shorthand, which wiped the `--pf-av-img` longhand the
  renderer writes.
- The app overflowed horizontally at 360px (topbar clusters wanted 374px inside
  a 340px bar).

- **Sign-in — the binder wall**: the sign-in screen's background is a binder
  page drifting behind the card. Three alternating rows of sleeve pockets with
  eight local Pokémon scans and six MTG thumbnails (Scryfall CDN, verified),
  plus empty pockets that explain the game. Rows travel left to right on one
  transform keyframe each, duplicated for a seamless loop; a radial veil keeps
  the card the subject; reduced-motion stops the drift. Built in `boot.js`,
  animated in `chrome.css`. Presentation only.

- **Card art is cached on the device, not just in the browser cache.** TCGdex
  and Scryfall both send `max-age=31536000, immutable`, so a returning player
  was already getting scans from Chrome's HTTP cache (measured: 27 album tiles,
  0 bytes transferred, 275 ms) — but that cache is a bounded LRU the browser
  evicts under disk pressure, and Safari drops it for a site left idle 7 days.
  `sw.js` now keeps images from `assets.tcgdex.net` / `cards.scryfall.io` /
  `cards.scryfall.net` in Cache Storage (`packdrop-art-v1`, version-independent
  so a deploy never wipes it, capped at 1500 scans, ~25–40 MB, oldest-first,
  with an evict-and-retry when the quota fills). Verified with the browser cache
  wiped: 21/21 scans came back from Cache Storage, 0 bytes, album row painted in
  292 ms. First-ever visits are unchanged — that cost is bandwidth, and lazy
  loading already keeps it to the tiles on screen.

- **PRODUCT DATA: the fourth figure was clipped on desktop.** The ledger is four
  columns inside a ~356px panel, so each cell is ~88px wide at ANY window size —
  but the value was sized from the viewport (`4.2vw`, then a flat 18px), so
  "126/111" rendered 104px and the cell's overflow guard cut it to "126/11"
  beside "7/7". The value is now sized to the cell from its own length
  (`--pd-n` + `142cqw / n`, capped at 22px desktop / 27px phone) and sits in a
  fixed 23px band so the four labels share one baseline (a centred cell used to
  drop its value 5px when its label fitted on one line). Measured at 1440:
  5 → 22px, Rare+ → 19.8, 0/191 → 19.1, 12/191 → 15.9, 126/111 → 14.1,
  1000/1000 → 10.6 — every one `scrollWidth <= clientWidth`, and identical at
  390 with the big numerals intact. sw VERSION v28 → v29 (a stylesheet change
  otherwise stays stale in the shell cache).
### Fixed
- **The MORE menu blanked the app.** `#tab-more` carries `.tab` for its look but
  owns a sheet, not a screen, and has no `data-tab` — so the shared tab handler
  cleared `.active` off every screen and then threw on the null lookup. Opening
  MORE hid the app behind the sheet, and dismissing the sheet left an empty
  screen (reproduced on the deployed build; the sheet's own items still worked,
  which is why it survived). A tab without a target screen now returns before
  touching the screen stack.
- **The week's set opened and kept nothing.** POP Series 3 was the current
  weekly set (weeks anchored 2026-11-16) but had no `pool_buckets` and no
  `pack_plans` row, so `claim_pack()` refused it. The client could not know:
  `refreshOpenSets()` reads `pack_plans`, which is deny-all to the client, so its
  seeded list still said "open on the server" and the failure fell into the
  local fallback. That fallback deals cards marked `legacy`, which have no
  `inventory` row — and the next `hydrateClaims()` (fired by any pool rebuild,
  or simply by opening the Collection) resets every entry from the server and
  deletes them. Net effect for the player: a full reveal, no cards, no XP-worth
  of progress, and nothing after a reload; the weekly price was never charged
  either, because `claim_pack` is the only thing that charges it. Fixed on both
  sides: `supabase/weekly-pop-plans.sql` seeds buckets + plans for POP 3–6
  (applied to the live project), and `acquirePull()` now treats
  `expansion not open` as a definitive answer — it remembers it for the session,
  says so, and never stands in with local cards; a failed claim on any weekly
  set no longer falls back at all.
- **POP 2 was charged 35 shards over the number it quoted.** Its `pack_plans`
  row kept the provisional 260 after the derived cost became 225, and
  `claim_pack` reads the row while the confirm dialog reads `WEEKLY_META` — the
  documented drift. The row now says 225.
- **Card detail: one inspection page, every door.** The cream card-inspection
  page was gated on `albumInspectCardId`, which only the collection album set,
  so the same sheet opened from the binder book, the pull rail, the reveal
  recap, the mint gallery or the market fell back to the old dark dialog.
  `openDetail()` now always opens the page. Two defects surfaced by making it
  the only presentation: the market's buy bar was a child of the scrolling sheet
  (a `backdrop-filter` container, so `position:fixed` scrolled with the page)
  and now lives on `body` at `z-index:150`, and the ≥820px centred layout
  clipped its top on short screens (`1440×640` put the kicker at y=−16) —
  centred with `margin:auto` instead, so an overflowing page starts at the top.
- **A card's picture and its language badge came from different questions.**
  POP 3 packs showed English scans under a FR badge (and French photos with no
  badge) because the reveal printed `slot.lang` — stamped by `claim_pack` before
  any art exists — while the image fell back to `card.image_large` (English) when
  the language scan had not resolved. Three surfaces fixed, one rule: the art
  must be the print the label names.
  · `renderCurrentSingle` points an unresolved non-English slot at its own
  language segment on the TCGdex CDN, claims the language only when that is the
  scan on screen, and drops the badge if the fallback lands on the English art.
  · `ownedDisplayImage` chose the scan by asking whether art existed for the APP
  language, not whether a copy was owned in it — with the UI in French, an
  English-only card rendered the French scan (left behind by a recycled copy)
  while its sheet said EN. It now resolves through `preferredViewLang()`, the
  same function the sheet prints from, then the language pack, then the path
  swap, then another owned language.
  · the pull rail/log and the pack recap printed the English scan even for a
  French pull; they now use the same resolver. Every swapped URL carries an
  `onerror` back to the English scan, so a translation that skipped a card can
  never leave an empty pocket.
  Measured: EN-only copy + stale FR art + UI FR → English scan on tile and
  sheet; FR-only copy with no stored scan → `/fr/` scan; FR slot in the reveal
  → FR art (600px, loaded) + FR badge; a slot claiming a language with no art
  (DE on POP) → English art, badge removed, no failed state.
- **The set / version pickers were unreachable.** `#collection-screen` carries a
  transform from its entry animation, and any transformed ancestor makes
  `position:fixed` children position against it — the set picker opened at
  y=6287, inside the page flow, off-screen. `#scope-sheet`, `#ex-scope-sheet`
  and `#wish-sheet` now live at body level, like `#exp-sheet`.
- **The card picker's grid overflowed its panel** (three fixed 110px columns in
  a 354px box → third column clipped) and ignored the sheet's 16px gutter.

### Changed
- **Profile — the collector's card, at card proportions.** The ID card was a
  1150px banner at desktop: avatar and name on the left, the wallet marooned at
  the far right, and an XP rule spanning the whole width, with four stat boxes
  underneath and no labels at 1440. It is now a 440px card — printed header
  band, punched hole, red spine, portrait window, name, level seal, a printed
  XP rule with tick marks, the wallet as a punched ledger strip and a barcode
  footer — with the shelf under it and one ruled ledger beside it (label left,
  value right, hairlines), which is the same ledger grammar as the pack's
  product data. Desktop is two columns that each flow on their own
  (`.pf-rail`), so nothing is stretched to fill the other column's height; the
  red `LV 1` slab in the title is gone because the level is already stamped on
  the card. Fixed on the way: stat labels that resolved to paper-on-cream and
  vanished (a `chrome.css` rule kept winning the cascade), a monogram portrait
  clamped to 0px wide by the base sheet's `max-width:calc(100% - 108px)`, and a
  name that broke mid-word ("COLLECTO / R") instead of sizing to the card.
- **Public profile — the same card, seen by a stranger.** The shared page now
  reuses the object vocabulary instead of its own: the hero is the same cream
  stock with spine, punch hole, portrait window and a vermilion level seal; the
  stat strip is the same ruled ledger (one column on a phone, two at desktop);
  featured cards sit in cream shelf panels with the art at its real 5:7; tabs
  are paper chips with an ink active state. The whole `#public-profile` block
  left `chrome.css` — a screen's own layer owns its screen — so the two pages
  can no longer drift apart rule by rule.
- **The stylesheets ship stripped too.** The eleven sheets are 872 KB of commented
  source; the page now loads `<name>.min.css`, built by `scripts/build-css.js`
  (comments out, whitespace runs collapsed — no rule merging, no value
  rewriting, so the cascade is untouched). Measured **872 KB → 650 KB raw,
  192 KB → 122 KB gzip (−36%)**, which is 71 KB off the boot; CSSOM rule counts
  are identical sheet by sheet (3070/319/206/123/126/126/63/74/63/85/124) and a
  computed-style signature of every element on every screen differs from the
  previous build by exactly the same 6 signatures a repeat run of the old build
  differs by — i.e. nothing. `tests/jscheck.js` compares each
  `source-sha256` header so an edited stylesheet that was not rebuilt fails the
  check. sw VERSION v32 → v33.
- **The bundle ships stripped.** `app.js` is the readable source; the page loads
  `app.min.js`, which terser reprints with comments and whitespace gone and no
  name mangling or compression — same AST, so no behaviour to re-verify beyond a
  normal smoke. 1.20 MB → 705 KB raw, **347 KB → 186 KB gzip (−46%)** on the
  largest asset the game has. `scripts/build-js.sh` rebuilds it; `tests/jscheck.js`
  compares the sha256 of `app.js` stamped in the bundle's header and fails the
  check instead of shipping a stale copy. sw VERSION v31 → v32.
- **Cold start — the document is no longer the game.** `index.html` shipped as a
  1.27 MB file with ~1.2 MB of game logic inline, so every visit re-downloaded
  the whole program as markup (363 KB gzip, 1.75 s of a 2.34 s load on a 4G
  phone profile) and a deploy of the HTML invalidated the JavaScript with it.
  The logic now lives in `app.js` (deferred, cached separately, precached by the
  worker), and the document is 68 KB / ~20 KB gzip. `tests/jscheck.js` now also
  parses every local `<script src>` — an inline-only check would have called a
  broken bundle OK.
- **Cold start — pools ship with the build.** A first visit to a TCGdex set made
  one API request per card (~190 at 8 concurrent connections, measured 194
  requests / 3.55 s to DOMContentLoaded). `pools/<code>-s1.json` now holds the
  pool the app itself built, so that visit fetches one 1.4–10 KB gzipped file
  instead: measured pool-ready 5.8 s → 0.9 s with 0 TCGdex requests, 191 cards
  and unchanged rarity buckets. A missing or invalid snapshot falls straight
  through to the live build, and the snapshot is written into the normal pool
  cache so everything downstream takes the returning-player path. Regeneration
  procedure: `scripts/build-pools.md`.
- **Collection — an unchanged grid is no longer rebuilt.** Switching to the tab
  rebuilt all ~190 tiles every time (measured 160 ms of main-thread work, 105
  style recalcs) even when nothing had changed. The grid is now keyed on the
  filters, language, pool size and a copy-count fingerprint of the collection:
  unchanged key → no rebuild (re-entry 221 ms → 90 ms of task work), and a pull,
  a filter, a language switch or a sort still redraws it. Verified: search
  filters to 36 tiles and back to 91, and a new owned card invalidates the key.
- **Sheets — picker, customisation, public profile**: the four chrome-heavy
  surfaces (full card picker, profile/binder customiser, shared profile page,
  set picker) were still the pre-shop navy sheet with antique-gold labels and
  gold gradient buttons. They now share the print grammar: cream stock with an
  ink rule, mono kicker, Dela title, paper chips and fields, one red slab; the
  public profile's stat band holds four cells on a phone and its hero art no
  longer runs under the bio.
- **V1 coherence pass — shared chrome**: the screens each restyled their hero and
  left the shared furniture behind. One paper-chip family for secondary tabs
  (binders, exchange, leaderboard) with a real active state and a 36px floor;
  paper fields for every search/sort control (the exchange mixed a dark input
  with a cream select in one row); paper empty states on the three screens that
  print them on ink, with descendant colours forced to the ink scale; tap
  targets raised to 40px (rewards claim, leaderboard tabs, profile share, weekly
  button); profile ledger labels readable (6.5px/48% → 9px/66%) and its title no
  longer wraps to three lines on a phone. Also three default-state bugs: the
  exchange's three tabs shipped with no labels, neither binder tab was ever
  current (`COL.tab` was initialised to a value that does not exist among the
  tabs), and the leaderboard's pinned "you" strip rendered as an empty red bar.
  New layer `chrome.css`, loaded last. Also the sign-in surface (the one full
  screen outside `#app` and still in the old palette: navy field, gold gradient
  button, and a `Sign up` control that rendered as a clipped 30×30 box) — cream
  card, ink rule, red slab. Spec: `docs/coherence-audit-v1.md`.
- **Opening — the pull, in the shop's print direction**: the booster reveal is
  no longer its own art direction. Ink room with the lantern's red glow and the
  shop's sunburst behind the card; the sleeve is the product from the counter
  (cream stock, one vermilion print band, gold rules, red wax seal, barcode);
  the card sits on a cream paper mat with an ink rule and one printed rarity
  edge; the card back is the same stock with a red frame hexagon; the summary is
  a paper sheet with a poster banner, the best pull taped on and a ruled haul
  strip; the action is the shop's red slab. Four real defects came out with it:
  `overflow:hidden` flattened the 3D flip so the art never presented (a mirrored
  back did), the sleeve beat never played because nothing added `.active` to
  `#reveal-pack`, the tier hooks wrote `data-tier` onto a detached node and so
  never fired, and the phone CTA sat under the dock. Presentation only. Spec:
  `docs/opening-redesign.md`.
- **Leaderboard — "the arena board"**: the ranking is an arcade scoreboard now.
  A red glow over three placards, #1 lifted and ringed in gold on a red step,
  #2 silver, #3 bronze; underneath, a scored board with the rank numeral in its
  own tab, the player line and the score at the edge. Your own row is red with a
  taped rank, and when your rank is off the page a pinned bar carries it. Also
  fixed two base-sheet traps: the tab row was rendering 4px tall (clipped), and
  at >=900 the podium and the list were being laid out as two side-by-side
  columns. Presentation only. Spec: `docs/leaderboard-arena.md`.
- **Profile — "the collector's card"**: the account panel is now a laminated ID
  card (cream stock, red spine, punched hole, level pressed on as a stamp, XP as
  a printed rule, wallet as a ledger) with a display case of five cards under it —
  foil first, then rarity, taken from the save and opening the usual card sheet.
  The four stat boxes became one ruled ledger band. Presentation only; the
  renderers, the save and the progression maths are untouched. Spec:
  `docs/profile-identity.md`.
- **Atelier — "the workshop"**: the personalisation store rebuilt as a bench in a
  back room. Pegboard wall, the mascot standing at a cream bench with the
  station's lead, two station plates instead of tabs, and every catalogue item
  pinned up as a specimen (board, brass pin, sample, price tag) with `Worn` as a
  red stamp and `Owned` as an ink outline. Nothing about the catalogue, its
  prices or the buy RPC changed. Spec: `docs/atelier-shop-redesign.md`.
- **Exchange — "the trading counter"**: the marketplace rebuilt in the shop's own
  visual language instead of a product grid. Cream listings with a torn price tag
  hanging off the artwork, the seller printed under the name, rarity/print tags,
  one BUY bar (muted with the reason when unaffordable), paper tabs for Market /
  Your listings / Your activity, a two-row control block (search + sort, then one
  scrolling filter strip) that becomes a single line on desktop, and empty states
  where both personal tabs used to render blank. The card sheet now carries a
  fixed buy footer for the listing it was opened from, and the purchase
  confirmation is a receipt rather than the shared dark dialog. Spec:
  `docs/exchange-redesign.md`.

### Added
- **Atelier**: commission-based crafting for both Pokémon and Magic, with requirement
  gating, elemental/colour resonance, deterministic scoring with a grade pedigree,
  seeded success rolls, downgrade-on-failure and tier rewards. Spec: `docs/atelier.md`.
- **30th Celebration — Classic Collection**: the 30 gold-bordered reprints added to the
  set (metadata from TCGdex, scans vendored under `assets/30c/`). Set is now 191 cards.
- **Reveal sequence**: spotlight stage, rarity-driven auras, hero-scale card, designed
  load state, summary pedestal.
- **Reward shortcut** on the pack summary when a pull creates a claimable level reward.
- **Booster sleeve**: series line, card count and year printed on the wrapper, with a
  per-series weave.

### Changed
- **Art direction** reworked end to end ("Obsidian Gallery"): tokens, shell, packs,
  collection, detail sheet, Atelier and nav share one visual language. Log: `docs/redesign.md`.
- **30th Celebration slot 3** now matches published rates — Common 70% · Illustration
  Rare 20% · Classic Collection 10%. Guaranteed Pikachu Rare stays in the last slot only,
  so a pack holds exactly one Pikachu print.
- Collection opens on **All** instead of an empty "Owned" filter.
- **Rewards screen rebuilt as a prize counter** (`rewards.css`): level rewards as perforated
  claim tickets under a CLAIM ALL slab, the daily login as a seven-stamp card (claimed days
  pressed in red, today ringed in gold), missions as cream sheets, and achievements as a
  trophy wall of medals with next-tier progress and payout. Spec: `docs/rewards-redesign.md`.
- **Binder screen rebuilt as a personal album** (`binder.css`): a shelf of physical binders
  (spine, studs, title label, the rarest card in the window), then a binder you open — page
  spreads of nine cream pockets with ring holes, page tabs, numbers and washi tape. Cards can
  be dragged between pockets; the order is the stored order, so a transfer cannot duplicate or
  lose a card. Pages turn with arrows, dots or a swipe; the dock stays reachable. Spec:
  `docs/binder-redesign.md`.
- **Collection screen rebuilt as an album** (`collection.css`): a cream cover carrying the
  count, completion seal, printed ledger and a tear-off recycle strip; set index tabs with
  per-set completion; taped recent pulls; binder pockets for owned cards and ghosted slots
  for missing ones; a full-page card inspection. Filters collapse into one sticky-scope
  strip. Spec and measurements: `docs/collection-redesign.md`.

### Fixed
- **RGB Mew art**: the three chase prints had no TCGdex artwork; scans vendored and mapped by
  card id, so the collection denominator is the full 191 and no card renders a placeholder.
- **Reveal stuck on "Loading art…"** — `img.decode()` never settles for CDN images; load
  events are now the source of truth, with a timeout and a low-res retry.
- **Spinner painted over loaded art** (styles set `display:flex` unconditionally).
- **Overlays stacking inside the page** — `#app > *` was overriding fixed positioning.
- **Daily login overflow** below ~1150px (163px past the panel); now reflows, 2 columns on phones.
- **Expansion titles truncated** to 14px in the rail at every width.
- **Signup nudge** no longer covers the first pack's reward.
- **Index files consolidated**: `TEST_index*.html` removed; `index.html` is the single
  shipped build.

## Notes
- Pull-rate sources and per-slot tables: `docs/pull-rates.md`.
- Supporter/Energy/Item role effects and Atelier scoring weights: `docs/atelier.md`.
