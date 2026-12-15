# Product

<!-- impeccable:product-schema 1 -->

> Written by `/impeccable init` on 2026-12-15 from repository evidence and the
> owner's brief. The structured interview timed out without answers, so every
> item marked **[inferred]** is drawn from the README, NOTICE.md, the live
> schema and the 2026-12 launch audit — confirm or correct them.

## Platform

web

## Users

**[inferred]** Collectors who want to open trading-card boosters without paying
and keep what they pull: they land from a shared binder/profile link, open a
free booster, and grow a collection. Secondary: trading-minded players who list
duplicates on the Exchange and price cards against live market feeds. Playtest
cohort so far is small (36 accounts, 8 on the leaderboard).

## Product Purpose

**[inferred]** A browser-based trading-card collection game: open boosters built
on published pull rates, keep what you pull, fill binders other players can
walk through, buy cosmetics with earned shards, and trade from a
server-authoritative wallet. Success = a stranger can open a pack in one tap,
understand the odds, and come back tomorrow for a free pack.

## Positioning

**[inferred]** Honest numbers: booster composition is modelled per set from
published pull-rate studies (never invented), and packs are drawn server-side
(`claim_pack`) so the drop odds are the product, not a claim. A static,
buildless web app with no framework and no paid tier.

## Operating Context

**[inferred]** Played in a phone or desktop browser, installable as a PWA and
usable offline once visited. Players share binders and profiles as links
(`#p/<uuid>`), which open without an account. Ongoing contributor workflow:
vanilla JS in `app.js` → `app.min.js` (build-js.sh, sha-stamped), per-screen
minified CSS, service-worker shell versioning, curated card pools under
`pools/`, Supabase for accounts/wallets/listings.

## Capabilities and Constraints

- Boosters with real per-set slot structure and finish tiers (Pokémon via
  TCGdex, Magic via Scryfall; 16 sets shipped).
- Free packs accrue over time (one per 20 minutes, level-scaled cap 6→10);
  collector level grants bonus packs. No paywall: **[inferred]** a player can
  always earn packs by waiting or playing.
- Collection with dedupe/duplicates, per-set completion, market valuation;
  Binders (public/private, cover/shelf/layout); Atelier cosmetics bought with
  shards; Exchange listings with a 5% fee; Arena (10 floors, 6 dungeons);
  shareable Profiles with showcase and share card; Leaderboard.
- EN / FR throughout; installable PWA with a service-worker shell.
- Server authority: anything tradeable lives in Postgres — wallets, inventory,
  listings, pack claims. Client owns display and layout only. **[inferred]**
  Trade gate: 20 pack claims before listing.
- Economy facts: shards are the only currency; earn sources currently verified
  server-side are daily login (100/day), recycling copies, and initial import.
  Client-asserted earns (quests, level-up, atelier) were switched off in
  December 2026 because the client named the amount — replacement is an open
  decision.
- **Undecided:** whether client-side earns get a separate non-tradeable soft
  currency or move server-side; whether to require email confirmation + CAPTCHA
  before public launch; custom SMTP for password reset.

## Brand Commitments

- **Unofficial, non-commercial fan project** — not affiliated with Nintendo,
  Creatures, GAME FREAK, The Pokémon Company, Wizards of the Coast, Hasbro or
  Square Enix (NOTICE.md). Card artwork is the rights holders' and is not
  covered by the MIT licence.
- No paid randomised packs, no cash-out, no third-party IP monetisation
  **[inferred]** — stated in the audit's legal section and consistent with
  NOTICE.md.
- Name: PackDrop. Bilingual EN/FR presentation.

## Evidence on Hand

- `README.md` — feature list, stack, architecture.
- `NOTICE.md` — rights-holder credits and fan-use statement.
- `docs/` — 18 design/feature notes (pull rates, economy, per-screen redesigns).
- `docs/launch-audit-2026-12.md` — verified launch-readiness findings.
- `pools/*.json` — shipped per-set pools; `assets/` — 30 vendored scans + og.png.
- Live data: 36 accounts, 4.7k inventory rows, 1.7k pack claims, 245 trades,
  8 leaderboard players (Dec 2026).
- No testimonials, press or benchmarks on hand.

## Product Principles

1. **The numbers are the product** — pull rates and draws are honest and
   server-side; never invent a rate.
2. **Free to play, no paywall** — time and play earn packs; no real-money
   randomness or cash-out.
3. **The server owns anything tradeable** — the client never names an amount,
   a price, or an entitlement.
4. **A shared link is a first impression** — profiles and binders open for a
   stranger with no account.
5. **No third-party IP monetisation** — fan-project good faith, credits
   visible in the product.

## Accessibility & Inclusion

- EN/FR UI with `<html lang>` following the switch. **[inferred]** WCAG AA is
  the working target (focus-visible rings on controls, reduced-motion
  alternatives present in CSS); current gaps are listed in the December audit
  (small functional text, contrast, heading order, Escape coverage).
