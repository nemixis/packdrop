# Collection screen — "The Album" (redesign v1)

Branch: `feature/collection-album`. Visual + UX pass only. No gameplay, no data model,
no filter semantics changed: every host id the renderers and handlers use is preserved.

## 1. Reference

The packs screen (`redesign.css`, "card shop" v5) is the visual authority: ink room
`#141319`, cream stock `#F6EEDC`, vermilion `#F0452F`, gold `#FFC63D`, Dela Gothic One for
display, JetBrains Mono for printed labels, 2px ink borders, hard offset shadows, halftone
plate, the shop mascot, Japanese print accents.

The collection is the same shop, one room further in: the player's album lying on the counter.

## 2. Concept

Not an inventory table — **a physical trading-card album**:

- The overview is the **album cover**: cream stock, a red printed band, a big count set in
  display type, a circular collector's **seal** for completion, and a printed ledger
  (owned / duplicates / recycle value) separated by hairlines, never by boxes.
- **Set tabs** stick out under the cover like index tabs in a binder — one per TCG set, each
  with its own completion bar. Tapping one applies that scope (same `applyScope()` call the
  old scope sheet uses).
- **Recent pulls** are photographs tucked into the page: real card scans, taped corners, a red
  NEW stamp. The mascot presents them.
- The wall is the **binder page**: owned cards sit in cream pockets with an ink frame and a
  rarity tab; missing cards are dark empty slots with a faint ghost of the artwork, so what you
  own is legible from three metres away.
- Card inspection is a **display page**: the card becomes the hero, on cream, with a printed
  spec block (set, number, rarity, ownership) beside it.

Deliberate omissions: no new card fields, no fake stats, no per-card actions that did not
already exist.

## 3. Layout map

Mobile (360–430), single column, ~390px of chrome before the first row of cards:

```
[ topbar (global) ]
[ album head    — MY ALBUM · マイアルバム / Collection // <scope>     [127/191] ]
[ album cover   — 127 /191  + 66% seal   |  OWNED / DUPES / VALUE ledger ]
[ set tabs      — ALL · 30th Celebration 66% · …  (horizontal scroll) ]
[ recent strip  — 5 taped cards + mascot ]
[ controls      — search | sort | owned ]
[ filter strip  — ◎ All Sets ▾ | All · Rarity chips … (one scrolling row) ]
[ binder grid   — 3 columns ]
```

Desktop ≥1100: the right sidebar is removed on this screen only (the album now carries its
own overview + recent pulls, so the panel was duplication) and the album uses the full width:

```
[ head .................................. [127/191] ]
[ album cover (1.55fr)    |  recent pulls (0.85fr) ]
[ set tabs ]
[ controls: search | sort | owned ]
[ filter strip ]
[ binder grid — 5 to 7 columns ]
```

## 4. Component grammar

| Element | Treatment |
| --- | --- |
| Album cover | cream `#F6EEDC`, 2px ink border, 4px/5px hard offset shadow, halftone at 6%, washi tape at the corners |
| Count | Dela Gothic One, clamp(38px, 13vw, 64px), ink; `/ 191 CARDS` in mono underneath |
| Completion seal | `assets/design/seal.svg` + % in display type, rotated −8deg |
| Ledger | big numerals over 8.5px mono labels, hairline rules between, no containers |
| Set tab | paper tab, rounded bottom corners, ink border, 3px completion bar, gold when complete |
| Recent card | 5/7 print, 2px ink border, tape strip, NEW stamp, click = inspect |
| Tile (owned) | cream pocket + ink card + rarity tab (corner, rotated −3°) + count chip |
| Tile (missing) | dark slot, dashed ink frame, artwork ghosted at 30%, same geometry |
| Filter chip | paper pill, ink text; active = vermilion fill, cream text |
| Inspect sheet | full-screen on phone, 2-column page on desktop, cream stock, printed spec rows |

## 5. Functionality contract (unchanged)

`#binder-grid` + `.bcard[data-id]` clicks → `openDetail`; `#scope-row` → scope sheet;
`#set-filter-row` → `setFilter`; `#filter-row` → `binderFilter`; `#binder-search`,
`#binder-sort-btn`, `#binder-owned-btn`; `#cs-recycle` → recycle sheet; `#binder-progress`,
`#col-filter-label`, `#col-stats` still written by the existing renderers. New hosts
(`#col-recent`, `#col-sets`) are filled by `renderCollectionStats()`.

Performance: the existing batched render (`BATCH_SIZE` + IntersectionObserver) is kept; tiles
gain `content-visibility` so a 1,000-card wall does not paint off-screen rows.

## 6. Measured (this build)

Verified in the app at each width (`document.getElementById('collection-screen')`), not estimated:

| width | columns | tile | grid top | screen overflow |
| --- | --- | --- | --- | --- |
| 360 | 3 | 108 | 650 | none (`scrollWidth === clientWidth`) |
| 390 | 3 | 114 | 650 | none |
| 430 | 3 | 127 | 650 | none |
| 768 | 5 | 134 | 626 | none (app width lifted from the 460px phone cap) |
| 1024 | 5 | 168 | 626 | none |
| 1440 | 6 | 204 | 608 | none |
| 1920 | 7 | 242 | 608 | none |

Chrome at 1440: head 73, cover 210, tabs 49, recent 210 (side by side), controls 40,
filter strip 42. On a phone the tabs move up between the cover and the recent strip so
they read as the cover's index tabs; the progress rule, mascot, packs cell and recent
caption are dropped below 520px.

Interaction checks: rarity chip (18 tiles, all `rk-rare`), owned filter (11 of 18), search,
scope sheet (26 rows), set tabs (scope + progress re-render), sort, recycle sheet, and a
keyboard Enter on a tile all reach the existing handlers unchanged.

## 7. Known gaps

- Only the sets whose pools are loaded appear as index tabs (the local build has one).
- The `?dev=1` service-worker skip does not bust `collection.css` in the HTTP cache; iterate
  with CDP `Network.setCacheDisabled(true)` or a reviewed rule may simply be an old file.
