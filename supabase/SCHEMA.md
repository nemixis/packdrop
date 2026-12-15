# Live schema inventory (project mpriuxbhdfgdtsfhvpxt)

Written from the live database, because the migrations in this folder do not
cover it: `public_profile`, `public_binder_cosmetics`, `unlock_expansion`,
`recycle_copies` and the whole market layer exist only in Supabase. If the
project is lost, this file is the map back. Keep it current when you ship SQL.

## Tables (18) — RLS on for every one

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

Every write path is a function, not a table grant. That is the right shape: keep
`INSERT`/`UPDATE` grants off these tables.

## Functions (35), `[def]` = SECURITY DEFINER

```
_bank_lock(p_uid uuid) [def]
_level_for_xp(p_xp bigint)
_pack_cap(p_level integer)
_pick(p_exp text, p_bucket text)
buy_listing(p_listing_id uuid) [def]
buy_pack_open(p_booster text) [def]
cancel_listing(p_listing_id uuid) [def]
claim_pack(p_expansion text, p_lang text, p_booster text) [def]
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
public_binder_cosmetics(p_user_id uuid) [def]
public_profile(p_user_id uuid) [def]
pullable_finishes(p_expansion text) [def]
recycle_copies(p_card_key text, p_qty integer, p_lang text, p_finish text) [def]
seller_names(p_ids uuid[]) [def]
trade_gate_ok(p_uid uuid) [def]
trade_gate_status() [def]
trade_ping() [def]
unlock_expansion(p_expansion text) [def]
wallet_balance() [def]
wallet_credit(p_amount bigint, p_reason text) [def]
wallet_import(p_amount bigint) [def]
wallet_spend(p_amount bigint, p_reason text) [def]
```

## Grants after hardening-2026-12.sql (live-verified)

- `wallet_credit` and `wallet_import` — **service_role only**. `wallet_credit`'s
  `wallet_caps` rows (`quest`, `atelier`) were deleted in the same change; the table
  is now empty, so any client call answers "permission denied" before reaching reason
  validation. Verified as `anon` and as `authenticated`.
- Pure internal helpers — **postgres / service_role only** (no client role):
  `_bank_lock`, `_level_for_xp`, `_pack_cap`, `_pick`, `ensure_wallet`,
  `listings_fill_expansion`, `trade_gate_ok`, `wishlist_matches`, `notification_state`,
  `notify_wishlist`. Client never calls them; SECURITY DEFINER callers run as owner.
- `anon` keeps execute on exactly four public reads: `leaderboard`,
  `public_profile`, `public_binder_cosmetics`, `seller_names`.
- Every other function — `authenticated` only. The 2026-11 pass locked only 7
  functions; the rest still carried `=X/postgres` (PUBLIC) until 2026-12. When in
  doubt read `pg_proc.proacl`, not the migration file.

## Known open items

- Closing `wallet_credit` removed the client-asserted quest / level / atelier shard
  rewards (they now pay nothing). Replacing them needs either a server-verifiable
  signal or a non-tradeable soft currency — a product decision, not a migration.
- `wallet_spend(p_amount, p_reason)` still takes a client reason string (self-only,
  but it pollutes `wallet_events` reasons). Lock the reason set server-side.
- No table DDL here — this is an inventory, not a dump. Run `scripts/backup.sh`
  (`pg_dump --schema-only`) and commit the output before opening the doors.
