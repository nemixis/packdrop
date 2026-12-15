-- Hardening 2026-12: close the client-named mint and revoke PUBLIC execute.
--
-- Why: the 2026-11 pass locked only 7 functions. pg_proc.proacl still showed
-- `=X/postgres` (PUBLIC execute) on the rest, so `anon` could call them, and
-- wallet_credit still took its amount and reason from the client (verified: a
-- fresh account minted 600 shards in two calls; ledger showed 9,908 quest
-- shards across 6 users).
--
-- Apply statement by statement through the SQL editor: a multi-statement
-- revoke/grant batch can fail to route while each statement alone succeeds.
-- Verify afterwards with the queries at the bottom.

-- ---------------------------------------------------------------- P0: mint
-- Remove the client-named earn reasons. quest and atelier were credited by
-- the client calling wallet_credit; nothing server-side can verify them.
delete from public.wallet_caps where reason in ('quest', 'atelier');

-- wallet_credit now has NO client role: only service_role keeps execute.
revoke execute on function public.wallet_credit(bigint, text) from authenticated;

-- ------------------------------------------------- P1: PUBLIC execute sweep
-- Internal helpers and per-user functions: no anon, authenticated only.
revoke execute on function public._bank_lock(uuid) from public, anon;
revoke execute on function public._level_for_xp(bigint) from public, anon;
revoke execute on function public._pack_cap(integer) from public, anon;
revoke execute on function public._pick(text, text) from public, anon;
revoke execute on function public.buy_listing(uuid) from public, anon;
revoke execute on function public.buy_pack_open(text) from public, anon;
revoke execute on function public.cancel_listing(uuid) from public, anon;
revoke execute on function public.claim_pack(text, text, text) from public, anon;
revoke execute on function public.cosmetic_buy(text) from public, anon;
revoke execute on function public.cosmetic_catalogue() from public, anon;
revoke execute on function public.ensure_wallet() from public, anon;
revoke execute on function public.expire_listings() from public, anon;
revoke execute on function public.list_card(text, integer, bigint, text, text) from public, anon;
revoke execute on function public.listings_fill_expansion() from public, anon;
revoke execute on function public.my_activity(integer) from public, anon;
revoke execute on function public.my_inventory() from public, anon;
revoke execute on function public.my_inventory_sets() from public, anon;
revoke execute on function public.notification_state() from public, anon;
revoke execute on function public.notify_wishlist(text, text, bigint, uuid) from public, anon;
revoke execute on function public.pullable_finishes(text) from public, anon;
revoke execute on function public.trade_gate_ok(uuid) from public, anon;
revoke execute on function public.trade_gate_status() from public, anon;
revoke execute on function public.trade_ping() from public, anon;
revoke execute on function public.wishlist_matches(text, text) from public, anon;

-- Public reads a stranger's shared link needs: keep anon on these four.
revoke execute on function public.leaderboard(integer) from public;
grant execute on function public.leaderboard(integer) to anon, authenticated;
revoke execute on function public.public_binder_cosmetics(uuid) from public;
grant execute on function public.public_binder_cosmetics(uuid) to anon, authenticated;
revoke execute on function public.public_profile(uuid) from public;
grant execute on function public.public_profile(uuid) to anon, authenticated;
revoke execute on function public.seller_names(uuid[]) from public;
grant execute on function public.seller_names(uuid[]) to anon, authenticated;

-- ------------------------------------------------ verification (run after)
-- select proname, pg_get_function_identity_arguments(oid) as args,
--        has_function_privilege('anon', oid, 'execute') as anon_exec,
--        has_function_privilege('authenticated', oid, 'execute') as auth_exec
-- from pg_proc p join pg_namespace n on n.oid = p.pronamespace
-- where n.nspname = 'public' and p.prokind = 'f'
--   and (has_function_privilege('anon', oid, 'execute')
--        or proname = 'wallet_credit')
-- order by proname;
-- Expected: anon_exec true ONLY for leaderboard, public_binder_cosmetics,
-- public_profile, seller_names; wallet_credit auth_exec false.
-- select * from wallet_caps;  -- expected: empty
