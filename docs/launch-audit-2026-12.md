# PackDrop launch audit — December 2026

Prepared before opening PackDrop to strangers. Verified against the deployed build
(`https://nemixis.github.io/packdrop/`, byte-identical to this repo at `cd5d74c`, SW `v51`,
`node tests/jscheck.js` green) and the live Supabase project `mpriuxbhdfgdtsfhvpxt`.

What was actually run:
- Full walkthrough on a throwaway probe account (signup → open booster → reveal ×5 → add to
  collection → every one of the 8 tabs), watching `window.onerror`,
  `unhandledrejection` and `console.error`. No console errors on any tab.
- Anonymous load of a shared profile (`#p/<uuid>`) in a fresh tab.
- Live RPC probes as `anon` and as `authenticated` (curl against `/rest/v1/rpc/*`).
- Live ledger read (`wallet_events`, `wallet_caps`, `pack_claims`, `inventory`, `listings`).
- Impeccable detector over the deployed URL: 85 findings (37 `undersized-ui-text`,
  10 `gray-on-color`, 1 `low-contrast`, 2 `skipped-heading`, 3 `radial-spotlight-glow`,
  rest advisory).
- Probe account and its rows were deleted after the audit.

---

## Health score

| # | Dimension | Score | Key finding |
|---|-----------|-------|-------------|
| 1 | Accessibility | 2 | 37 functional labels at 8–9.5px, 10 gray-on-color labels, 2 skipped heading levels, Escape missing on most overlays |
| 2 | Performance | 3 | 204 KB gz JS + 78 KB gz CSS, pools lazy-loaded, no layout thrash observed |
| 3 | Theming | 3 | Token-based CSS vars; a few hardcoded colours in JS-built dialogs |
| 4 | Responsive | 3 | No horizontal overflow on any tab; reveal finish CTA clipped at 787px viewport height |
| 5 | Implementation Integrity | 3 | Coherent, product-specific system; detector prompts are mostly device-level style calls |
| **Total** | | **14/20** | **Good** |

**Implementation Integrity verdict: PASS.** This is a real product, not a template. The launch
blockers are backend, not visual.

---

## P0 — blocks a public launch

### 1. `wallet_credit` is still a client-named mint

- **Where**: `public.wallet_credit(p_amount bigint, p_reason text)`, executable by
  `authenticated`; `wallet_caps` rows `quest` (400/day) and `atelier` (200/day).
- **Why it matters**: any signed-in client can call the RPC with any capped reason and name
  the amount (`≤ 500`). That is 600 shards/day with zero gameplay. Shards buy packs, unlock
  sets, buy cosmetics and buy exchange listings, so this inflates the whole economy; the
  moment trading opens it is manufactured value.
- **Verified**: probe account minted 600 shards in two HTTP calls:
  `wallet_credit(400,'quest')` → 400, `wallet_credit(200,'atelier')` → 600.
  Live ledger shows `quest` has already paid **9,908 shards across 6 users** (192 events) —
  the hole is in use. `atelier` 205 shards / 2 users.
- **Fix (same change, both halves)**:
  1. Replace each remaining earn with a server-verified RPC (pattern already used by
     `claim_daily_login`, `recycle_copies`, `unlock_expansion`).
  2. Delete the `quest` and `atelier` rows from `wallet_caps`.
  3. Revoke `wallet_credit` from `authenticated` until each earn has its own RPC.
  For earns the server cannot observe (client combat, craft rolls), either move them
  server-side or split to a non-tradeable soft currency.

---

## P1 — before opening the doors

### 2. PUBLIC execute still on ~27 functions

`hardening-2026-11.sql` only locked 7 functions. `pg_proc.proacl` still shows `=X/postgres`
on most of them, so `anon` can execute them despite `SCHEMA.md` saying "authenticated only".

- **Verified**: anon call to `_bank_lock('<any user uuid>')` returned another player's
  free-pack bank (`free_left`, `bonus`, `accrued_at`, `cap`) and creates a
  `free_pack_bank` row for that user. `_bank_lock`, `trade_gate_ok(p_uid)` and any other
  SECURITY DEFINER helper taking a client-chosen uuid are the dangerous shape.
- **Fix**: `revoke execute on function public.<fn>(<args>) from public, anon;` for every
  function, then `grant execute ... to authenticated` explicitly (and `anon` only for the
  public reads that need it: `leaderboard`, `public_profile`, `public_binder_cosmetics`,
  `seller_names`). Re-verify both roles with curl after the change.

### 3. No backup exists yet

`scripts/backup.sh` is committed but has never produced a dump: no
`/opt/data/packdrop-backups`, no schema file in the repo. `supabase/SCHEMA.md` is a map, not
a dump. Before testers multiply:

1. `./scripts/backup.sh` (schema only) and commit the output under `supabase/`.
2. Restore it once into a scratch project and check a balance and an inventory come back.
3. Confirm which Supabase plan is active (Free = no automatic backups).

### 4. Password-reset email deliverability

Signup auto-confirms (`email_confirmed_at` set instantly, so email confirmation is off).
The "Update password" flow exists but on Supabase's built-in SMTP only project-team
addresses receive mail. Set custom SMTP or remove the flow until it can deliver.

### 5. Visible legal notice

`NOTICE.md` is complete, but nothing in the app links to it — the only public line is the
meta description. Add a credits / "unofficial, non-commercial" entry in Settings before
public launch. (Fan-project rights position unchanged: no paid packs, no cash-out, no
third-party IP monetisation.)

---

## P2 — next pass

| Issue | Evidence | Fix |
|---|---|---|
| `wallet_spend(p_amount, p_reason)` client-named reason | arbitrary strings enter `wallet_events`, polluting economy monitoring | fixed reason table or server-side reason set |
| Shared link opened via in-session hash keeps auth gate on top | `public-screen` opens under `#auth-screen` (z100); fresh load works | on hashchange to `#p/` or `#u/`, close the gate |
| Reveal finish CTA below the fold at 787px height | measured button bottom 834 vs viewport 787 | pin the action bar above the fold |
| 37 labels below 11px (8–9.5px) | `#auth-tagline`, `#auth-switch-text/btn`, `#wb-clock`, `.wb-badge`, `.wb-sub` | raise to ≥11px functional floor |
| 10 `gray-on-color` labels on gated shelf cards; `.pd-seal` 3.2:1 contrast | detector | brighten label colours / seal text |
| Heading skips: Atelier h1→h3, Rewards h1→h3 | detector | add h2 or demote |
| Escape closes `more-sheet`, `odds-overlay`; not settings, detail-sheet, list, recycle, unlock, confirm, binder modals | 6 Escape handlers for 29 overlay ids; verified live press | one delegated Escape handler, topmost by z-index, clicks the real close control |
| Open signup, no captcha/rate limit | 36 accounts in a closed test; bots are trivial | email confirmation + Supabase auth rate limits / CAPTCHA |
| Regression suites not in repo | `run_all.py` + `check_*.py` live in `/opt/data/projects/packdrop/tests`; CI only runs `jscheck.js` | commit the suites (with the fixed Chromium path) |

---

## What is working well (keep)

- **Server-authoritative pack drawing** — `claim_pack` draws the slots and the cards;
  `seed` + `pack_claims` give an audit trail.
- **Verified RPCs** — `claim_daily_login` (one-shot per day), `recycle_copies` (checks
  claimed copies leave the inventory), `unlock_expansion` (checks set price and balance).
- **`wallet_import`** is service-role only.
- **RLS on all 22 tables**; config tables deny-all by design; `telemetry_events`, `reports`,
  `feedback` are insert-only and unreadable by clients (telemetry 3,361 rows, feedback 1).
- **Observability** — crash capture + telemetry + in-app feedback sheet are wired.
- **First-run welcome modal with a real CTA** (verified on a clean profile).
- **Moderation** — leet-folded name guard + a styled report sheet into an insert-only table.
- **Share surface** — OG/Twitter meta, 1200×630 `og.png`; a shared profile renders for an
  anonymous visitor on a fresh load.
- **PWA** — versioned shell (`packdrop-shell-v51`), `jscheck` confirms `app.min.js` and
  the 11 minified stylesheets match their sources.

---

## Recommended order

1. **[P0]** Close the mint: delete `quest`/`atelier` cap rows + revoke `wallet_credit` from
   `authenticated`; verify `wallet_credit` now answers "permission denied" as a user and
   "unknown reason" for the deleted reasons.
2. **[P1]** Revoke PUBLIC execute on the remaining functions; verify as anon and
   authenticated. Take and restore-test a schema backup.
3. **[P1]** SMTP for password reset; credits/notice link in Settings.
4. **[P2]** `/impeccable clarify` + `/impeccable layout` for the clipped CTA and small type;
   `/impeccable harden` for the Escape/overlay contract; `/impeccable polish` last.

## Applied 2026-12-15 (backend only — no client deploy)

| Item | Status | Evidence |
|---|---|---|
| P0 `wallet_credit` mint | **Closed** | `wallet_caps` rows `quest` + `atelier` deleted (`wallet_caps` now empty); execute revoked from `authenticated`. As auth: `{"code":"42501","message":"permission denied for function wallet_credit"}`. `claim_daily_login` still works one-shot (`claimed:true` then `claimed:false, reason:"already"`) |
| P1 PUBLIC execute sweep | **Closed** | 25 functions revoked from `public, anon`; 10 internal helpers also revoked from `authenticated`; `anon` keeps only `leaderboard`, `public_profile`, `public_binder_cosmetics`, `seller_names`; `wallet_balance` now auth-only. As anon: `_bank_lock` → 42501; `leaderboard` / `public_profile` still 200 |
| P1 smoke after lockdown | **Pass** | As a fresh probe account: `claim_pack` ×2 (free bank accrual), `my_inventory`, `cosmetic_catalogue`, `trade_gate_status`, `trade_ping`, `pullable_finishes` all answered normally |
| P1 backup | **Partial** | `supabase/schema-snapshot-2026-12.sql` generated from the live catalog (22 tables, 45 constraints, 34 indexes, RLS + 17 policies, 5 sequences). Function bodies (41 KB) are NOT in it — no `supabase` CLI/login on this box, so `scripts/backup.sh` still needs one run by the owner. No restore test yet |
| Probe accounts | **Deleted** | `probe-*`, `probe2-*`, `probe3-*`, `probe4-*` verified absent from `auth.users` |
| P2 client-asserted earns | **Closed (server) / client built, not deployed** | `supabase/earns-2026-12.sql`: trigger on `pack_claims` feeds `collector_progress`; `claim_level_reward`, `claim_quest`, `claim_quest_bonus`, `atelier_claim` each pay from server-held facts (one claim per level / per quest-period / per commission+owned card); `recycle_copies` logs to `recycle_log`. Client adopts server XP (`progress_state`) and calls the RPCs; failed atelier craft pays 0. Verified end-to-end against the live DB on a probe account (level 2 at 317 XP, level reward +5, d_open +30, d_rare +20, atelier +10, recycle quest progress 1); probe deleted. Client build is local only — needs a push/deploy |

## Applied 2026-12-15 — part 2 (remaining P1s)

| Item | Status | Evidence |
|---|---|---|
| P1 #3 backup | **Closed (schema + functions)** | `supabase/schema-full-2026-12.sql` (76 KB): 29 tables, constraints, indexes, RLS + 17 policies, **48 functions with live bodies**, 3 economy views, triggers and the table/function ACL. Every function body checked against the live catalog by length (48/48 exact). Restore test into a scratch project and a data dump (`backup.sh --with-data`) are still owner actions — no CLI/DB password on this box |
| P1 #4 password reset | **Resolved — no email dependency** | The in-app "Update password" calls `sb.auth.updateUser({ password })` on the live session (`app.js`…) — no email is sent. There is no forgot-password flow. Supabase's built-in SMTP only matters if a reset-by-email flow is added later; signup still auto-confirms |
| P1 #5 legal notice | **Closed** | Settings → "Legal & credits" (fan-project / rights holders / data sources / MIT) in EN + FR (`settingsLegal`, `legalFan`, `legalArt`, `legalData`); auth gate carries a one-line "Unofficial, non-commercial fan project · Pokémon © … · MTG © Wizards of the Coast" footer (`authLegal`), in flow under the card on short laptop heights |
| P2 reveal CTA / type floor / grey labels / Escape / FR leaks | **Closed** | UI audit pass (commit `21e71e3`, `a87022e`, `4bd5576`): see `.impeccable/audit/` reports — detector warnings 59 → 8 (remaining 8 are documented deliberate prompts) |
| P2 wallet_spend reason | **Closed** | `supabase/p2-2026-12.sql`: reason restricted to `unlock` / `unlock:<code>` (tested: `'hack'` → `unknown reason`), execute revoked from public/anon/authenticated → service_role only (`proacl` live = postgres + service_role). No client path calls it: unlocks go through `unlock_expansion` (server price), cosmetics through `cosmetic_buy` |
| P2 shared-link-in-session gate | **Closed** | `maybeOpenPublicProfileFromHash` now lifts `#auth-screen` when a `#p/…` link is opened mid-session, and `backToProfile` sends a signed-out visitor back to the gate on the landing screen (hash cleared). Verified in browser: gate → paste hash → public card visible → back → gate on packs |
| P2 open signup | **Partially closed** | Auth config (live): `site_url` was `http://localhost:3000` → fixed to `https://nemixis.github.io/packdrop/`, `uri_allow_list` set to the Pages URL, `password_min_length` 6 → 8 (copy updated EN/FR). **Still open:** CAPTCHA needs a provider secret (hCaptcha/Turnstile keys — owner to provide); email confirmation stays off (`mailer_autoconfirm`) until custom SMTP exists; HIBP leaked-password check refused by Supabase (Pro plan only, `entitlement_required`) |
| P2 regression suites into repo | **Seed added; full port deferred** | `tests/smoke.py` committed and passing (boot clean, gate + labels + legal footer in viewport, shared-link mid-session lifts gate and back returns to gate, EN↔FR toggle). The older suites on disk still target the retired single-file `TEST_index.html` bed and a dead Chromium path; porting them is its own project |
| P2 bonus: guest 401 | **Closed** | `pullable_finishes` (authenticated-only) was fired by a signed-out visitor at boot → console 401 on the gate. Now gated on `currentUserId` |

## Commands used for verification

```bash
# anon
curl -s -X POST "$URL/rest/v1/rpc/wallet_credit" -H "apikey: $ANON" \
  -H "Content-Type: application/json" -d '{"p_amount":100,"p_reason":"quest"}'
# authenticated (probe token)
curl -s -X POST "$URL/rest/v1/rpc/wallet_credit" -H "apikey: $ANON" \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"p_amount":400,"p_reason":"quest"}'
```

```sql
-- live ACL check (don't trust the migration file)
select proname, pg_get_function_identity_arguments(oid) as args,
       p.proacl::text,
       has_function_privilege('anon', oid, 'execute') as anon_exec,
       has_function_privilege('authenticated', oid, 'execute') as auth_exec
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.prokind = 'f' order by proname;

-- who is minting
select reason, count(*) n, sum(delta) total, count(distinct user_id) users
from public.wallet_events where delta > 0 group by reason order by total desc;
```
