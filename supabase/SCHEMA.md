# Live schema inventory (project mpriuxbhdfgdtsfhvpxt)

Written from the live database, because the migrations in this folder do not
cover it: `public_profile`, `public_binder_cosmetics`, `unlock_expansion`,
`recycle_copies` and the whole market layer exist only in Supabase. If the
project is lost, this file is the map back. Keep it current when you ship SQL.

## Tables (29) — RLS on for every one

| table | policies | access |
|---|---|---|
| profiles | 3 | read/update own; insert own |
| wallets | 1 | select own only — writes via RPC |
| wallet_events | 1 | select own only |
| inventory | 1 | select own only |
| listings | 1 | `status='active' OR seller_id=auth.uid()` |
| cosmetic_items | 1 | catalogue read |
| cosmetic_owned | 1 | select own |
| notifications | 1 | select own |
| pack_claims | 1 | select own |
| trades_activity | 1 | select own |
| unlocks | 1 | select own |
| wishlist | 1 | select own |
| free_pack_bank, pack_plans, pool_buckets, recycle_rates, set_prices, wallet_caps | 0 | **deny-all by design** — read only through security-definer RPCs |
| collector_progress, xp_rarity, level_claims, quest_defs, quest_claims, recycle_log, atelier_claims | 0 | **deny-all by design** (added by earns-2026-12.sql) — read only through RPCs |
| daily_claims, feedback, reports, telemetry_events | 1 | insert-only for feedback / reports / telemetry; daily_claims via claim_daily_login |

Every write path is a function, not a table grant. That is the right shape: keep
`INSERT`/`UPDATE` grants off these tables.

## Functions, `[def]` = SECURITY DEFINER

```
_bank_lock(p_uid uuid) [def]
_level_for_xp(p_xp bigint)
_pack_cap(p_level integer)
_pick(p_exp text, p_bucket text)
_award_pack_xp() [def]            -- trigger on pack_claims: XP into collector_progress
_rarity_for_bucket(p_bucket text) -- bucket -> rarity for XP and quests
_xp_for_rarity(p_rarity text)
_period_start(p_kind text) / _period_key(p_kind text)
_quest_progress(p_uid uuid, p_kind text, p_metric text) [def]
atelier_claim(p_commission text, p_card_key text, p_grade text) [def]
buy_listing(p_listing_id uuid) [def]
buy_pack_open(p_booster text) [def]
cancel_listing(p_listing_id uuid) [def]
claim_daily_login() [def]
claim_level_reward(p_level integer) [def]
claim_pack(p_expansion text, p_lang text, p_booster text) [def]
claim_quest(p_kind text, p_id text) [def]
claim_quest_bonus(p_kind text) [def]
cosmetic_buy(p_item text) [def]
cosmetic_catalogue() [def]
ensure_wallet() [def]
expire_listings() [def]
free_pack_bank() [def]
leaderboard(p_limit integer) [def]
list_card(p_card_key text, p_qty integer, p_price bigint, p_lang text, p_finish text) [def]
listings_fill_expansion()
my_activity(p_limit integer) [def]
my_inventory() [def]
my_inventory_sets() [def]
notification_state() [def]
notify_wishlist(p_card_key text, p_lang text, p_price bigint, p_seller uuid) [def]
progress_state() [def]
public_binder_cosmetics(p_user_id uuid) [def]
public_profile(p_user_id uuid) [def]
pullable_finishes(p_expansion text) [def]
quest_state() [def]
recycle_copies(p_card_key text, p_qty integer, p_lang text, p_finish text) [def]
seller_names(p_ids uuid[]) [def]
trade_gate_ok(p_uid uuid) [def]
trade_gate_status() [def]
trade_ping() [def]
unlock_expansion(p_expansion text) [def]
wallet_balance() [def]
wallet_credit(p_amount bigint, p_reason text) [def]   -- service_role only, no client path
wallet_import(p_amount bigint) [def]                  -- service_role only
wallet_spend(p_amount bigint, p_reason text) [def]               -- service_role only, reason = unlock / unlock:<code>
wishlist_matches(p_card_key text, p_lang text) [def]
```

## Grants after hardening-2026-12.sql + earns-2026-12.sql (live-verified)

- `wallet_credit` and `wallet_import` — **service_role only**. `wallet_caps` is
  empty; nothing calls `wallet_credit` from the client any more.
- Client earns are now: `claim_level_reward`, `claim_quest`,
  `claim_quest_bonus`, `atelier_claim`, `claim_daily_login`, `recycle_copies`,
  `claim_pack` → `progress_state` / `quest_state` (read), `wallet_balance`.
  The client never sends an amount: XP comes from the pack_claims trigger,
  quest progress from `_quest_progress`, atelier reward from the commission.
- Pure internal helpers — **postgres / service_role only** (no client role):
  `_bank_lock`, `_level_for_xp`, `_pack_cap`, `_pick`, `ensure_wallet`,
  `listings_fill_expansion`, `trade_gate_ok`, `wishlist_matches`,
  `notification_state`, `notify_wishlist`, `_rarity_for_bucket`,
  `_xp_for_rarity`, `_period_start`, `_period_key`, `_quest_progress`,
  `_award_pack_xp`.
- `anon` keeps execute on exactly four public reads: `leaderboard`,
  `public_profile`, `public_binder_cosmetics`, `seller_names`.
- Every other function — `authenticated` only. When in doubt read
  `pg_proc.proacl`, not the migration file: new functions get PUBLIC execute
  by default and must be revoked right after create.

## Known open items

- The atelier grade roll is still client-side (cosmetic only); the server bounds the payout to one claim per (commission, owned card) and records the claimed grade.
- Quest periods are UTC (daily = 00:00 UTC, weekly = Monday 00:00 UTC); the
  client timers count local midnight. Small offset for non-UTC players.
- `wallet_spend` is closed to client roles (`p2-2026-12.sql`): service_role only,
  reason validated to `unlock` / `unlock:<code>`.
- `supabase/schema-full-2026-12.sql` is the committed schema backup: 29 tables,
  constraints, indexes, RLS + policies, 48 function bodies (length-verified
  against the live catalog), 3 economy views, triggers, table + function ACL.
  Restore test and a data dump (`scripts/backup.sh --with-data`) still owner-run.
- Auth config (live): `site_url` = https://nemixis.github.io/packdrop/,
  `uri_allow_list` = the same, `password_min_length` = 8, `mailer_autoconfirm` =
  true until custom SMTP exists; CAPTCHA/HIBP not enabled.
