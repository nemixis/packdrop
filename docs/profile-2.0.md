# Profile 2.0 — identity, studio, public card

Branch: `feat/profile-2.0` (off `dev`). Not merged to `main`.

## What was there before

One screen (`#profile-screen`) doing four jobs at once: account paperwork
(sign in / sign out / create account / unlock sets) sat at the bottom of the
collector card, customisation was a set of pencils and two unrelated sheets
(`#cos-sheet` for frame/banner/name, the showcase popover for theme/bio/featured),
and "public" was the *same* screen with the pencils hidden (`#u/<uuid>`,
`PF_VIEW.owner`). The shared link worked — `public_profile(uuid)` is a
SECURITY DEFINER RPC readable by `anon` — but the page a stranger got was
visibly the owner's dashboard minus buttons.

## The three surfaces

| surface | route | who renders it | data |
|---|---|---|---|
| **My Profile** | Profile tab | `renderProfileScreen()` | local save |
| **Profile Studio** | `#pf-studio-btn` → `#studio-screen` | `renderStudio()` | a draft copy of the save |
| **Public Profile** | `#p/<uuid>` (`#u/<uuid>` still works) | `renderPublicScreen()` | `public_profile` RPC only |

The public card is reachable **without an account**: boot skips both the
first-run card and the `REQUIRE_ACCOUNT` gate when the hash is a profile link,
and `public_profile` is granted to `anon`.

## One component, two hosts

```
pubCardHtml(data, opt)        ← the collector card, as markup
   ├── renderPublicScreen()   data = RPC payload
   ├── studio preview         data = localCardData() + the draft
   └── "open public page"     data = the draft
```

`localCardData()` builds an object with **exactly the RPC's shape** from the
local save. That is the whole anti-drift mechanism: the preview is not a
re-implementation of the public page, it is the same function fed local data.
The previous public page drifted because there were two renderers.

## Data (save)

`buildProfileSnapshot()` / `applyProfileSnapshot()` gained three keys:

- `collectorTitle` — a `TITLES` id (`lv:10`). Titles are **earned by level**,
  never bought: no currency, no reward, no unlock track. `currentTitle()`
  re-checks the level, so a hand-edited save cannot wear one it has not reached.
- `visibility.isPublic` — absent means public (see below).
- `showcase` — theme / banner / bio / featured. It used to live only in
  `profiles.showcase`, which a guest has no row in, so a guest's Studio work
  vanished on reload. A signed-in player's copy is still overwritten by the
  server one when it loads.

## Data (server)

`supabase/profile-2.0.sql` replaces `public_profile(uuid)` and adds:

- `cosmetics { slot: {id, payload} }` — the visitor owns nothing and has no
  catalogue, so a paid frame/banner arrives painted instead of blank.
- `title`
- `completion { code: {owned, total} }` — pool buckets are arrays per bucket,
  so a set's size is the SUM of `jsonb_array_length`.
- `badges: [id]` — the client owns the labels and the medal art.
- visibility: explicit `false` returns `{"hidden": true}` (no name, no id).

**Visibility defaults to public when the key is absent.** Every card written
before the switch was readable; silently flipping them private would break
every link already shared. Only an explicit `false` hides.

## Studio: draft, not auto-save

`STUDIO.draft` is a copy of `{theme, bio, banner, featured, cosmetics, title,
avatar}`. Edits mutate the draft and repaint only the preview; **Save**
(`studioCommit()`) writes `SHOW.data`, `cosmeticsEquipped`, `collectorTitle`,
`avatarPref`, then `saveProfile()` + `saveShowcase()`. **Cancel** asks before
throwing the draft away when it is dirty. The pencils on the card itself still
auto-save, exactly as before — quick edits stay quick.

## CSS ownership

`profile.css` gained sections 12–16 and owns all three surfaces. Two rules it
had to fight:

- `#app #profile-screen{display:grid}` (base sheet) put `.pf-top` in a 440px
  track, so its own `minmax(0,1fr)` column resolved to **0px**. Scoped override
  `#app #profile-screen.active{display:block}` at ≥1100.
- `body.pc-bare` collapses `#app` to one track, but `.screen` is pinned to
  `grid-column:2` by the shell — hiding the rail/tabbar alone leaves an implicit
  670px column and the whole page renders off-centre. `grid-column:1/-1` on the
  screen is the fix.

## Known limits

- `#public-profile` (the old sheet) is still in `index.html` and unreachable.
  Its markup and the `.pp-*` rules in `profile.css` are dead; removing them is a
  separate, mechanical commit.
- The Studio's cosmetic trays need `cosmetic_catalogue()`, which is
  `authenticated`-only, so a signed-out visitor sees the empty-state copy
  ("Sign in to wear frames bought in the Atelier") rather than the catalogue.
- The owner's own `#p/<id>` renders from the **local** save, not the RPC. On a
  device where the save is stale the owner sees the stale card; a stranger
  always sees the server truth.
