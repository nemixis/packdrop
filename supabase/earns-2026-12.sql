-- Earns moved server-side (December 2026) — replaces the client-asserted
-- wallet_credit reasons removed by hardening-2026-12.sql.
--
-- Principle: the client never names an amount. Each earn now has its own RPC
-- that derives the entitlement from server-held facts:
--   * XP + level  : collector_progress, fed by a trigger on pack_claims
--                   (drawn cards -> bucket -> rarity -> xp, new-card bonus,
--                   first-pack-of-set bonus). Level rewards are paid from
--                   that server XP, one claim per level.
--   * Quests      : progress computed from pack_claims / inventory /
--                   recycle_log for the current UTC period; claim_quest pays
--                   the server-owned def; claim_quest_bonus pays the all-3.
--   * Atelier     : atelier_claim pays once per (commission, card_key) for a
--                   card the player actually owns (inventory). The grade roll
--                   itself is still client-side (cosmetic only).
--   * Arena       : deliberately not wired (not live).
--
-- Apply statement by statement. New functions get PUBLIC execute by default —
-- every one of them must be revoked after create.

-- ------------------------------------------------------------------- tables
create table if not exists public.collector_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  xp bigint not null default 0,
  updated_at timestamptz not null default now()
);
create table if not exists public.xp_rarity (
  rarity text primary key,
  xp integer not null
);
create table if not exists public.level_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  level integer not null,
  claimed_at timestamptz not null default now(),
  shards bigint not null,
  bonus_pack integer not null default 0,
  primary key (user_id, level)
);
create table if not exists public.quest_defs (
  kind text not null,
  id text not null,
  metric text not null,
  target integer not null,
  reward integer not null,
  primary key (kind, id)
);
create table if not exists public.quest_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null,
  id text not null,
  period_key text not null,
  claimed_at timestamptz not null default now(),
  reward bigint not null,
  primary key (user_id, kind, id, period_key)
);
create table if not exists public.recycle_log (
  id bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  qty integer not null,
  at timestamptz not null default now()
);
create table if not exists public.atelier_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  commission text not null,
  card_key text not null,
  grade text,
  reward bigint not null,
  claimed_at timestamptz not null default now(),
  primary key (user_id, commission, card_key)
);

alter table public.collector_progress enable row level security;
alter table public.xp_rarity enable row level security;
alter table public.level_claims enable row level security;
alter table public.quest_defs enable row level security;
alter table public.quest_claims enable row level security;
alter table public.recycle_log enable row level security;
alter table public.atelier_claims enable row level security;

create index if not exists recycle_log_user_idx on public.recycle_log (user_id, at desc);
create index if not exists level_claims_user_idx on public.level_claims (user_id);

-- -------------------------------------------------------------------- seeds
insert into public.xp_rarity(rarity, xp) values
  ('common',1), ('uncommon',2), ('rare',6), ('mythic',15), ('doubleRare',8),
  ('ultraRare',20), ('illustrationRare',14), ('specialIllustrationRare',35),
  ('hyperRare',80), ('megaAttackRare',26), ('art',1)
on conflict (rarity) do update set xp = excluded.xp;

insert into public.quest_defs(kind, id, metric, target, reward) values
  ('daily','d_open','packs',5,30),
  ('daily','d_rare','rare',1,20),
  ('daily','d_dupe','dupes',5,20),
  ('weekly','w_open','packs',15,150),
  ('weekly','w_rare','rare',5,150),
  ('weekly','w_new','new',20,150)
on conflict (kind, id) do update set metric = excluded.metric, target = excluded.target, reward = excluded.reward;

-- one-time seed of the server XP from whatever the client last saved, so
-- existing players keep their level; from here on the trigger is the source.
insert into public.collector_progress(user_id, xp)
select id, coalesce((profile->'stats'->>'collectorXp')::bigint, 0) from public.profiles
on conflict (user_id) do nothing;

-- ------------------------------------------------------------------ helpers
create or replace function public._rarity_for_bucket(p_bucket text)
returns text language sql immutable as $$
  select case
    when p_bucket is null then 'common'
    when p_bucket in ('token','art','artCard') then 'art'
    when p_bucket in ('classicCollection','pikachuRare','futuristicRare','rgbRare','blackWhiteRare') then 'common'
    when p_bucket = 'specialIllustrationRare' then 'specialIllustrationRare'
    when p_bucket = 'illustrationRare' then 'illustrationRare'
    when p_bucket = 'ultraRare' then 'ultraRare'
    when p_bucket = 'hyperRare' then 'hyperRare'
    when p_bucket = 'megaAttackRare' then 'megaAttackRare'
    when p_bucket = 'doubleRare' then 'doubleRare'
    when p_bucket ilike '%mythic%' then 'mythic'
    when p_bucket ilike '%rare%' then 'rare'
    when p_bucket ilike '%uncommon%' then 'uncommon'
    else 'common'
  end;
$$;

create or replace function public._xp_for_rarity(p_rarity text)
returns integer language sql stable as $$
  select coalesce((select xp from public.xp_rarity where rarity = p_rarity), 1);
$$;

create or replace function public._period_start(p_kind text)
returns timestamptz language sql stable as $$
  select case when p_kind = 'weekly'
    then (date_trunc('week', (now() at time zone 'utc')) at time zone 'utc')
    else (date_trunc('day', (now() at time zone 'utc')) at time zone 'utc') end;
$$;

create or replace function public._period_key(p_kind text)
returns text language sql stable as $$
  select case when p_kind = 'weekly'
    then to_char(date_trunc('week', (now() at time zone 'utc')), 'IYYY-"W"IW')
    else to_char((now() at time zone 'utc'), 'YYYY-MM-DD') end;
$$;

-- ------------------------------------------------------------------- XP feed
create or replace function public._award_pack_xp()
returns trigger language plpgsql security definer set search_path = public as $$
declare c jsonb; v_key text; v_seen text[] := '{}'; v_xp bigint := 0;
begin
  if not exists (select 1 from public.pack_claims where user_id = new.user_id and expansion = new.expansion and id <> new.id) then
    v_xp := v_xp + 50;
  end if;
  for c in select value from jsonb_array_elements(new.cards) loop
    v_key := (c->>'card_key') || '|' || coalesce(c->>'lang','en') || '|' || coalesce(c->>'finish','normal');
    v_xp := v_xp + public._xp_for_rarity(public._rarity_for_bucket(c->>'bucket'));
    if not (v_key = any(v_seen)) then
      v_seen := v_seen || v_key;
      if not exists (select 1 from public.inventory where user_id = new.user_id
        and card_key = c->>'card_key' and lang = coalesce(c->>'lang','en') and finish = coalesce(c->>'finish','normal')) then
        v_xp := v_xp + 8;
      end if;
    end if;
  end loop;
  if v_xp > 0 then
    insert into public.collector_progress(user_id, xp) values (new.user_id, v_xp)
    on conflict (user_id) do update set xp = public.collector_progress.xp + excluded.xp, updated_at = now();
  end if;
  return new;
end $$;

drop trigger if exists pack_claims_award_xp on public.pack_claims;
create trigger pack_claims_award_xp after insert on public.pack_claims
  for each row execute function public._award_pack_xp();

-- ------------------------------------------------------------- progress read
create or replace function public.progress_state()
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_xp bigint := 0;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  select coalesce((select xp from public.collector_progress where user_id = v_uid), 0) into v_xp;
  return jsonb_build_object(
    'xp', v_xp,
    'level', public._level_for_xp(v_xp),
    'claimed_levels', coalesce((select jsonb_agg(level order by level) from public.level_claims where user_id = v_uid), '[]'::jsonb));
end $$;

-- ---------------------------------------------------------- level rewards
create or replace function public.claim_level_reward(p_level integer)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_xp bigint; v_lvl int; v_shards bigint; v_pack int; v_bal bigint;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_level is null or p_level < 1 then raise exception 'bad level'; end if;
  v_xp := coalesce((select xp from public.collector_progress where user_id = v_uid), 0);
  v_lvl := public._level_for_xp(v_xp);
  if p_level > v_lvl then raise exception 'level not reached'; end if;
  v_shards := 5 + (p_level / 3);
  if p_level % 5 = 0 then v_shards := v_shards + 25 + ((p_level / 5) - 1) * 10; end if;
  v_pack := case when p_level % 3 = 0 then 1 else 0 end;
  insert into public.level_claims(user_id, level, shards, bonus_pack) values (v_uid, p_level, v_shards, v_pack)
    on conflict (user_id, level) do nothing;
  if not found then
    return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance(), 'bonus_pack', 0);
  end if;
  insert into public.wallets(user_id, shards) values (v_uid, v_shards)
    on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now()
    returning shards into v_bal;
  insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, v_shards, 'level', v_bal);
  if v_pack = 1 then
    insert into public.free_pack_bank(user_id, free_left, bonus)
      values (v_uid, coalesce((select (profile->'packsLeft'->>'left')::int from public.profiles where id = v_uid), 6), 1)
    on conflict (user_id) do update set bonus = public.free_pack_bank.bonus + 1, updated_at = now();
  end if;
  return jsonb_build_object('ok', true, 'already', false, 'reward', v_shards, 'shards', v_bal, 'bonus_pack', v_pack);
end $$;

-- --------------------------------------------------------------- quests
create or replace function public._quest_progress(p_uid uuid, p_kind text, p_metric text)
returns bigint language plpgsql stable security definer set search_path = public as $$
declare v_start timestamptz := public._period_start(p_kind);
begin
  if p_metric = 'packs' then
    return (select count(*) from public.pack_claims where user_id = p_uid and drawn_at >= v_start);
  elsif p_metric = 'rare' then
    return (select count(*) from public.pack_claims pc, jsonb_array_elements(pc.cards) c
             where pc.user_id = p_uid and pc.drawn_at >= v_start
               and coalesce(array_position(array['common','uncommon','rare','doubleRare','mythic','ultraRare','illustrationRare','specialIllustrationRare','hyperRare','megaAttackRare'], public._rarity_for_bucket(c->>'bucket')), 0) >= 3);
  elsif p_metric = 'new' then
    return (select count(*) from public.inventory where user_id = p_uid and source = 'claimed' and first_seen >= v_start);
  elsif p_metric = 'dupes' then
    return (select coalesce(sum(qty),0) from public.recycle_log where user_id = p_uid and at >= v_start);
  end if;
  return 0;
end $$;

create or replace function public.quest_state()
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_out jsonb := '{}'::jsonb; r record;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  for r in select kind, id, metric, target, reward from public.quest_defs order by kind, id loop
    v_out := jsonb_set(v_out, array[r.kind, r.id], jsonb_build_object(
      'metric', r.metric, 'target', r.target, 'reward', r.reward,
      'progress', public._quest_progress(v_uid, r.kind, r.metric),
      'claimed', exists(select 1 from public.quest_claims where user_id = v_uid and kind = r.kind and id = r.id and period_key = public._period_key(r.kind))));
  end loop;
  v_out := jsonb_set(v_out, array['daily','__bonus__'], jsonb_build_object('claimed',
    exists(select 1 from public.quest_claims where user_id = v_uid and kind = 'daily' and id = '__bonus__' and period_key = public._period_key('daily'))), true);
  v_out := jsonb_set(v_out, array['weekly','__bonus__'], jsonb_build_object('claimed',
    exists(select 1 from public.quest_claims where user_id = v_uid and kind = 'weekly' and id = '__bonus__' and period_key = public._period_key('weekly'))), true);
  return v_out;
end $$;

create or replace function public.claim_quest(p_kind text, p_id text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); d public.quest_defs; v_key text; v_prog bigint; v_bal bigint;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  select * into d from public.quest_defs where kind = p_kind and id = p_id;
  if not found then raise exception 'unknown quest'; end if;
  v_key := public._period_key(p_kind);
  v_prog := public._quest_progress(v_uid, p_kind, d.metric);
  if v_prog < d.target then raise exception 'quest not complete'; end if;
  insert into public.quest_claims(user_id, kind, id, period_key, reward) values (v_uid, p_kind, p_id, v_key, d.reward)
    on conflict (user_id, kind, id, period_key) do nothing;
  if not found then
    return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance());
  end if;
  insert into public.wallets(user_id, shards) values (v_uid, d.reward)
    on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now()
    returning shards into v_bal;
  insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, d.reward, 'quest', v_bal);
  return jsonb_build_object('ok', true, 'already', false, 'reward', d.reward, 'shards', v_bal);
end $$;

create or replace function public.claim_quest_bonus(p_kind text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_key text; v_need int; v_have int; v_bal bigint;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_kind not in ('daily','weekly') then raise exception 'bad quest kind'; end if;
  v_key := public._period_key(p_kind);
  select count(*) into v_need from public.quest_defs where kind = p_kind;
  select count(*) into v_have from public.quest_claims
    where user_id = v_uid and kind = p_kind and period_key = v_key and id <> '__bonus__';
  if v_have < v_need then raise exception 'quests not all claimed'; end if;
  insert into public.quest_claims(user_id, kind, id, period_key, reward)
    values (v_uid, p_kind, '__bonus__', v_key, case when p_kind = 'weekly' then 250 else 0 end)
    on conflict (user_id, kind, id, period_key) do nothing;
  if not found then
    return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance(), 'bonus_pack', 0);
  end if;
  if p_kind = 'weekly' then
    insert into public.wallets(user_id, shards) values (v_uid, 250)
      on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now()
      returning shards into v_bal;
    insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, 250, 'quest', v_bal);
    return jsonb_build_object('ok', true, 'already', false, 'reward', 250, 'shards', v_bal, 'bonus_pack', 0);
  end if;
  insert into public.free_pack_bank(user_id, free_left, bonus)
    values (v_uid, coalesce((select (profile->'packsLeft'->>'left')::int from public.profiles where id = v_uid), 6), 1)
  on conflict (user_id) do update set bonus = public.free_pack_bank.bonus + 1, updated_at = now();
  return jsonb_build_object('ok', true, 'already', false, 'reward', 0, 'shards', public.wallet_balance(), 'bonus_pack', 1);
end $$;

-- --------------------------------------------------------------- atelier
create or replace function public.atelier_claim(p_commission text, p_card_key text, p_grade text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_tier text; v_reward bigint; v_bal bigint; v_owned integer;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_commission is null or p_commission !~ '^(elemental|astral|prismatic)-(basic|advanced|expert)$' then
    raise exception 'unknown commission';
  end if;
  if p_card_key is null or length(p_card_key) > 80 then raise exception 'bad card'; end if;
  v_tier := split_part(p_commission, '-', 2);
  v_reward := case v_tier when 'expert' then 60 when 'advanced' then 25 else 10 end;
  select coalesce(sum(qty),0) into v_owned from public.inventory
    where user_id = v_uid and card_key = p_card_key and source = 'claimed';
  if v_owned <= 0 then raise exception 'card not owned'; end if;
  insert into public.atelier_claims(user_id, commission, card_key, grade, reward)
    values (v_uid, p_commission, p_card_key, case when p_grade in ('C','B','A','S','R','X','Z') then p_grade end, v_reward)
    on conflict (user_id, commission, card_key) do nothing;
  if not found then
    return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance());
  end if;
  insert into public.wallets(user_id, shards) values (v_uid, v_reward)
    on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now()
    returning shards into v_bal;
  insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, v_reward, 'atelier', v_bal);
  return jsonb_build_object('ok', true, 'already', false, 'reward', v_reward, 'shards', v_bal);
end $$;

-- ------------------------------------------------------------ recycle log
create or replace function public.recycle_copies(p_card_key text, p_qty integer, p_lang text, p_finish text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_have integer; v_rate bigint; v_total bigint; v_new bigint;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_qty is null or p_qty < 1 or p_qty > 99 then raise exception 'bad qty'; end if;
  select qty into v_have from public.inventory
    where user_id = v_uid and card_key = p_card_key and lang = p_lang and finish = p_finish and source = 'claimed';
  if coalesce(v_have,0) < p_qty then raise exception 'no such claimed copies'; end if;
  select r.shards into v_rate from public.pool_buckets b join public.recycle_rates r on r.bucket = b.bucket
    where b.cards ? p_card_key limit 1;
  if v_rate is null then raise exception 'no recycle rate for %', p_card_key; end if;
  update public.inventory set qty = qty - p_qty
    where user_id = v_uid and card_key = p_card_key and lang = p_lang and finish = p_finish;
  insert into public.recycle_log(user_id, qty) values (v_uid, p_qty);
  v_total := v_rate * p_qty;
  insert into public.wallets(user_id, shards) values (v_uid, v_total)
    on conflict (user_id) do update set shards = public.wallets.shards + v_total, updated_at = now()
    returning shards into v_new;
  insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, v_total, 'recycle', v_new);
  return jsonb_build_object('shards', v_new, 'earned', v_total, 'rate', v_rate);
end $$;

-- ------------------------------------------------------------------ grants
revoke execute on function public.progress_state() from public, anon;
grant execute on function public.progress_state() to authenticated;
revoke execute on function public.claim_level_reward(integer) from public, anon;
grant execute on function public.claim_level_reward(integer) to authenticated;
revoke execute on function public.quest_state() from public, anon;
grant execute on function public.quest_state() to authenticated;
revoke execute on function public.claim_quest(text, text) from public, anon;
grant execute on function public.claim_quest(text, text) to authenticated;
revoke execute on function public.claim_quest_bonus(text) from public, anon;
grant execute on function public.claim_quest_bonus(text) to authenticated;
revoke execute on function public.atelier_claim(text, text, text) from public, anon;
grant execute on function public.atelier_claim(text, text, text) to authenticated;

-- internal helpers + trigger fn: no client role at all
revoke execute on function public._rarity_for_bucket(text) from public, anon, authenticated;
revoke execute on function public._xp_for_rarity(text) from public, anon, authenticated;
revoke execute on function public._period_start(text) from public, anon, authenticated;
revoke execute on function public._period_key(text) from public, anon, authenticated;
revoke execute on function public._quest_progress(uuid, text, text) from public, anon, authenticated;
revoke execute on function public._award_pack_xp() from public, anon, authenticated;
