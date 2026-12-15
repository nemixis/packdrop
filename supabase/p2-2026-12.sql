-- P2 hardening — 2026-12-15
-- wallet_spend used to take a client-named reason. Nothing in the client needs
-- it any more (expansion unlocks go through unlock_expansion, which prices from
-- set_prices server-side; cosmetics through cosmetic_buy; packs through
-- claim_pack / buy_pack_open), so the reason is validated and the function is
-- closed to client roles entirely.

create or replace function public.wallet_spend(p_amount bigint, p_reason text)
returns bigint
language plpgsql
security definer
set search_path to 'public'
as $function$
declare v_uid uuid := auth.uid(); v_bal bigint; v_new bigint;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'bad spend amount'; end if;
  if p_reason is null or not (p_reason = 'unlock' or p_reason ~ '^unlock:[a-z0-9_-]{1,40}$') then
    raise exception 'unknown reason';
  end if;
  select shards into v_bal from public.wallets where user_id = v_uid for update;
  if coalesce(v_bal,0) < p_amount then raise exception 'not enough shards'; end if;
  update public.wallets set shards = shards - p_amount, updated_at = now() where user_id = v_uid returning shards into v_new;
  insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, -p_amount, p_reason, v_new);
  return v_new;
end $function$;

revoke all on function public.wallet_spend(bigint, text) from public, anon, authenticated;
grant execute on function public.wallet_spend(bigint, text) to service_role;
