# Building the shipped pool snapshots

A cold Pokémon set used to cost **one TCGdex round trip per card** — ~190 of them
at 8 concurrent connections. Measured on a 4G phone profile that was 3.5s to
DOMContentLoaded and 194 requests before the pack screen could deal anything.

`pools/<code>-<shape>.json` holds the pool **the app itself built**, so a first
visit downloads one ~1–10 KB gzipped file instead (measured: pool ready in 0.9s,
0 TCGdex requests).

## Why a browser and not a Node script

The snapshot has to match the exact shape the client rehydrates: `packPool()`
index packing, `_obtainable` flags from `markObtainable()`, the vendored Classic
Collection merge for `cel`, per-set `tcgdexSetId` and language list. Re-implementing `mapTcgdexCard` / `classifyPokemonSet` in Node would drift
from the client the first time a rarity rule changes. Driving the real app and
reading the cache it wrote is the only version-proof way to produce it.

## Procedure

1. Serve the repo and open the **dev** build (the `__pd*` hooks only exist with
   `?dev=1`):
   `python3 -m http.server 8901` → `http://127.0.0.1:8901/index.html?dev=1`
2. For each set code, load its pool through the app's own loader and wait for it:

   ```js
   window.__pdLoadPools('cel');                    // fire, do not await
   // poll in 1.5s steps until 'cel' is in Object.keys(window.pools)
   ```

3. Copy the cache entry the loader wrote, verbatim:

   ```js
   localStorage.getItem('pd:pools-cel-v28')        // → pools/cel-s1.json
   ```

   (The key prefix version comes from `poolCacheKey()` / the `sSet` prefix; grep
   for `pools-` if it changes.)
4. Sets to build — every `fetchTcgdexPokemonSet()` caller:

   `ah blk cel cri dlr meg mep pbl pfl wht pop1 pop2 pop3 pop4 pop5 pop6`

   MTG sets (ff/eoe/tla/ecl/spm/tmt) are Scryfall-paginated — a handful of
   requests, not a storm — so they are deliberately not snapshotted.
5. Bump `POOL_SNAPSHOT_SHAPE` in `app.js` and rename the files when the card
   mapping or the bucket rules change. The shape token lives in the **filename**,
   so a stale pool can never be served under a new shape.

## Rules

- A snapshot is a **fast path, never a source of truth**: `fetchPoolSnapshot()`
  runs `poolLooksValid()` and falls back to the live build, and it is written
  into the normal pool cache so the rest of the load is the returning-player
  path.
- Regenerate whenever `mapTcgdexCard`, `classifyPokemonSet`, `markObtainable` or
  a set's local-art tables change — otherwise first-visit players get a pool
  built by an older classifier.
- The service worker caches `/pools/*.json` in the versioned shell cache
  (same-origin statics are cache-first), so bump `VERSION` in `sw.js` in the
  same commit as a regeneration.
