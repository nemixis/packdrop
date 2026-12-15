-- PackDrop live schema + functions snapshot — project mpriuxbhdfgdtsfhvpxt, 2026-12-15
-- Generated FROM THE LIVE CATALOG (pg_class / pg_attribute / pg_constraint /
-- pg_indexes / pg_policies / pg_get_functiondef / pg_trigger), not from the
-- migration files. 29 tables, constraints, indexes, RLS + policies, trigger
-- functions, 48 functions with bodies, triggers and the live function ACL.
--
-- Restore path: run in a NEW empty Supabase project (auth schema present),
-- then re-apply `supabase/hardening-2026-12.sql` + `earns-2026-12.sql` grants
-- if you ever change roles. NOT included: row data (accounts, wallets,
-- inventory). For a full dump including data run `./scripts/backup.sh --with-data`
-- on a machine with the Supabase CLI + DB password.
--
-- This is the committed schema backup. Re-run it (or pg_dump --schema-only)
-- after any shipped SQL migration.

-- ---------------------------------------------------------------- sequences
create sequence if not exists public.feedback_id_seq;
create sequence if not exists public.reports_id_seq;
create sequence if not exists public.telemetry_events_id_seq;
create sequence if not exists public.trades_activity_id_seq;
create sequence if not exists public.wallet_events_id_seq;

-- ------------------------------------------------------------------- tables
create table public.cosmetic_items (
  id text primary key,
  kind text not null check (kind in ('profile','binder')),
  slot text not null,
  name_en text not null,
  name_fr text not null,
  blurb_en text not null default '',
  blurb_fr text not null default '',
  price integer not null check (price > 0),
  payload jsonb not null default '{}'::jsonb,
  sort integer not null default 0,
  active boolean not null default true
);

create table public.cosmetic_owned (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null references public.cosmetic_items(id) on delete cascade,
  acquired_at timestamptz not null default now(),
  primary key (user_id, item_id)
);

create table public.daily_claims (
  user_id uuid primary key,
  claimed_on date not null,
  updated_at timestamptz not null default now()
);

create table public.feedback (
  id bigint primary key default nextval('public.feedback_id_seq'),
  user_id uuid,
  anon_id text,
  screen text check (length(screen) <= 40),
  message text not null check (length(message) between 1 and 2000),
  created_at timestamptz not null default now()
);

create table public.free_pack_bank (
  user_id uuid primary key references auth.users(id) on delete cascade,
  free_left integer not null default 6,
  bonus integer not null default 0,
  accrued_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.inventory (
  user_id uuid not null references auth.users(id) on delete cascade,
  card_key text not null,
  lang text not null default 'en',
  finish text not null default 'normal',
  qty integer not null default 0,
  source text not null default 'claimed',
  first_seen timestamptz not null default now(),
  primary key (user_id, card_key, lang, finish)
);

create table public.listings (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references auth.users(id) on delete cascade,
  card_key text not null,
  lang text not null default 'en',
  finish text not null default 'normal',
  qty integer not null check (qty > 0),
  price bigint not null check (price between 1 and 100000),
  status text not null default 'active',
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '7 days'),
  expansion text
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind text not null,
  card_key text,
  lang text,
  finish text,
  listing_id uuid,
  price bigint,
  fee bigint,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.pack_claims (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  expansion text not null,
  seed text not null,
  cards jsonb not null,
  drawn_at timestamptz not null default now()
);

create table public.pack_plans (
  expansion text not null,
  booster text not null default 'play',
  plan jsonb not null,
  updated_at timestamptz not null default now(),
  price integer,
  primary key (expansion, booster)
);

create table public.pool_buckets (
  expansion text not null,
  bucket text not null,
  cards jsonb not null,
  primary key (expansion, bucket)
);

create table public.profiles (
  id uuid primary key references auth.users(id),
  profile jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  showcase jsonb not null default '{}'::jsonb
);

create table public.recycle_rates (
  bucket text primary key,
  shards bigint not null
);

create table public.reports (
  id bigint primary key default nextval('public.reports_id_seq'),
  reporter_id uuid,
  target_user uuid not null,
  target_kind text not null check (target_kind in ('profile','binder')),
  target_id text,
  reason text not null check (reason in ('name','content','spam','other')),
  status text not null default 'open',
  created_at timestamptz not null default now()
);

create table public.set_prices (
  expansion text primary key,
  cost bigint not null check (cost >= 0)
);

create table public.telemetry_events (
  id bigint primary key default nextval('public.telemetry_events_id_seq'),
  user_id uuid,
  anon_id text,
  kind text not null check (length(kind) <= 24),
  name text not null check (length(name) <= 64),
  meta jsonb,
  created_at timestamptz not null default now()
);

create table public.trades_activity (
  id bigint primary key default nextval('public.trades_activity_id_seq'),
  kind text not null,
  listing_id uuid,
  buyer_id uuid,
  seller_id uuid,
  card_key text,
  lang text,
  finish text,
  qty integer,
  price bigint,
  fee bigint,
  at timestamptz not null default now()
);

create table public.unlocks (
  user_id uuid not null references auth.users(id) on delete cascade,
  expansion text not null,
  unlocked_at timestamptz not null default now(),
  source text not null default 'purchase',
  primary key (user_id, expansion)
);

create table public.wallet_caps (
  reason text primary key,
  daily_cap bigint not null,
  note text
);

create table public.wallet_events (
  id bigint primary key default nextval('public.wallet_events_id_seq'),
  user_id uuid not null,
  delta bigint not null,
  reason text not null,
  balance_after bigint,
  at timestamptz not null default now()
);

create table public.wallets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  shards bigint not null default 0,
  updated_at timestamptz not null default now(),
  imported_at timestamptz,
  migrated_at timestamptz
);

create table public.wishlist (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  card_key text not null,
  lang text not null default 'en',
  finish text not null default 'normal',
  created_at timestamptz not null default now(),
  unique (user_id, card_key, lang, finish)
);

-- ------------------------------------------------------------ non-PK indexes
create index inventory_card_idx on public.inventory (card_key);
create index listings_active_idx on public.listings (status, expires_at);
create index listings_card_idx on public.listings (card_key, status);
create index listings_expansion_idx on public.listings (expansion, status);
create index listings_seller_idx on public.listings (seller_id, created_at desc);
create index notif_user_idx on public.notifications (user_id, is_read, created_at desc);
create index pack_claims_user_idx on public.pack_claims (user_id, drawn_at desc);
create index telemetry_events_created_idx on public.telemetry_events (created_at desc);
create index telemetry_events_name_idx on public.telemetry_events (name, created_at desc);
create index wallet_events_user_idx on public.wallet_events (user_id, at desc);
create index wishlist_user_idx on public.wishlist (user_id);

-- ------------------------------------------------------ RLS (on for all 22)
alter table public.cosmetic_items  enable row level security;
alter table public.cosmetic_owned  enable row level security;
alter table public.daily_claims    enable row level security;
alter table public.feedback        enable row level security;
alter table public.free_pack_bank  enable row level security;
alter table public.inventory       enable row level security;
alter table public.listings        enable row level security;
alter table public.notifications   enable row level security;
alter table public.pack_claims     enable row level security;
alter table public.pack_plans      enable row level security;
alter table public.pool_buckets    enable row level security;
alter table public.profiles        enable row level security;
alter table public.recycle_rates   enable row level security;
alter table public.reports         enable row level security;
alter table public.set_prices      enable row level security;
alter table public.telemetry_events enable row level security;
alter table public.trades_activity enable row level security;
alter table public.unlocks         enable row level security;
alter table public.wallet_caps     enable row level security;
alter table public.wallet_events   enable row level security;
alter table public.wallets         enable row level security;
alter table public.wishlist        enable row level security;

-- daily_claims, free_pack_bank, pack_plans, pool_buckets, recycle_rates,
-- set_prices, wallet_caps: RLS on, ZERO policies = deny-all by design; read
-- only through SECURITY DEFINER RPCs.

-- ------------------------------------------------------------------ policies
create policy "cosmetics readable by all" on public.cosmetic_items for select to public using (true);
create policy "own cosmetics readable" on public.cosmetic_owned for select to public using (auth.uid() = user_id);
create policy feedback_insert on public.feedback for insert to anon, authenticated with check (true);
create policy inventory_select_own on public.inventory for select to authenticated using (auth.uid() = user_id);
create policy listings_select_board on public.listings for select to authenticated using (status = 'active' or seller_id = auth.uid());
create policy notif_own on public.notifications for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy claims_select_own on public.pack_claims for select to authenticated using (auth.uid() = user_id);
create policy "insert own profile" on public.profiles for insert to public with check (auth.uid() = id);
create policy "read own profile" on public.profiles for select to public using (auth.uid() = id);
create policy "update own profile" on public.profiles for update to public using (auth.uid() = id);
create policy reports_insert on public.reports for insert to anon, authenticated with check (true);
create policy telemetry_insert on public.telemetry_events for insert to anon, authenticated with check (true);
create policy activity_select_own on public.trades_activity for select to authenticated using (buyer_id = auth.uid() or seller_id = auth.uid());
create policy own_unlocks on public.unlocks for select to authenticated using (user_id = auth.uid());
create policy wallet_events_own on public.wallet_events for select to authenticated using (auth.uid() = user_id);
create policy wallets_select_own on public.wallets for select to authenticated using (auth.uid() = user_id);
create policy wish_own on public.wishlist for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- ----------------------------------------------- tables added by earns-2026-12
create table public.collector_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  xp bigint not null default 0,
  updated_at timestamptz not null default now()
);
create table public.xp_rarity (
  rarity text primary key,
  xp integer not null
);
create table public.level_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  level integer not null,
  claimed_at timestamptz not null default now(),
  shards bigint not null,
  bonus_pack integer not null default 0,
  primary key (user_id, level)
);
create table public.quest_defs (
  kind text not null,
  id text not null,
  metric text not null,
  target integer not null,
  reward integer not null,
  primary key (kind, id)
);
create table public.quest_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null,
  id text not null,
  period_key text not null,
  claimed_at timestamptz not null default now(),
  reward bigint not null,
  primary key (user_id, kind, id, period_key)
);
create table public.recycle_log (
  id bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  qty integer not null,
  at timestamptz not null default now()
);
create table public.atelier_claims (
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
create index recycle_log_user_idx on public.recycle_log (user_id, at desc);
create index level_claims_user_idx on public.level_claims (user_id);

-- config rows (deny-all tables read only through RPCs)
insert into public.xp_rarity(rarity, xp) values
  ('common',1), ('uncommon',2), ('rare',6), ('mythic',15), ('doubleRare',8),
  ('ultraRare',20), ('illustrationRare',14), ('specialIllustrationRare',35),
  ('hyperRare',80), ('megaAttackRare',26), ('art',1);
insert into public.quest_defs(kind, id, metric, target, reward) values
  ('daily','d_open','packs',5,30), ('daily','d_rare','rare',1,20), ('daily','d_dupe','dupes',5,20),
  ('weekly','w_open','packs',15,150), ('weekly','w_rare','rare',5,150), ('weekly','w_new','new',20,150);

-- ============================================================ functions

CREATE OR REPLACE FUNCTION public._award_pack_xp()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare c jsonb; v_key text; v_seen text[] := '{}'; v_xp bigint := 0; begin if not exists (select 1 from public.pack_claims where user_id = new.user_id and expansion = new.expansion and id <> new.id) then v_xp := v_xp + 50; end if; for c in select value from jsonb_array_elements(new.cards) loop v_key := (c->>'card_key') || '|' || coalesce(c->>'lang','en') || '|' || coalesce(c->>'finish','normal'); v_xp := v_xp + public._xp_for_rarity(public._rarity_for_bucket(c->>'bucket')); if not (v_key = any(v_seen)) then v_seen := v_seen || v_key; if not exists (select 1 from public.inventory where user_id = new.user_id and card_key = c->>'card_key' and lang = coalesce(c->>'lang','en') and finish = coalesce(c->>'finish','normal')) then v_xp := v_xp + 8; end if; end if; end loop; if v_xp > 0 then insert into public.collector_progress(user_id, xp) values (new.user_id, v_xp) on conflict (user_id) do update set xp = public.collector_progress.xp + excluded.xp, updated_at = now(); end if; return new; end $function$;

CREATE OR REPLACE FUNCTION public._bank_lock(p_uid uuid)
 RETURNS TABLE(free_left integer, bonus integer, accrued_at timestamp with time zone, cap integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_xp bigint;
begin
  -- Seed once from the client's saved bank so nobody loses packs they already had.
  insert into public.free_pack_bank(user_id, free_left, bonus, accrued_at)
  values (p_uid,
          coalesce((select (profile->'packsLeft'->>'left')::int from public.profiles where id = p_uid), 6),
          0,
          coalesce((select to_timestamp((profile->'packsLeft'->>'accruedAt')::double precision / 1000.0) from public.profiles where id = p_uid), now()))
  on conflict (user_id) do nothing;
  select coalesce((profile->'stats'->>'collectorXp')::bigint, 0) into v_xp from public.profiles where id = p_uid;
  -- The row lock is the whole point: accrual and the spend must be one
  -- critical section, or two concurrent claims both read the same bank and
  -- each write back a value that ignores the other.
  return query
    select b.free_left, b.bonus, b.accrued_at, public._pack_cap(public._level_for_xp(coalesce(v_xp, 0)))
      from public.free_pack_bank b where b.user_id = p_uid for update;
end
$function$;

CREATE OR REPLACE FUNCTION public._level_for_xp(p_xp bigint)
 RETURNS integer
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
declare l int := 1;
begin
  while round(150 * power(l::double precision, 1.55)) <= p_xp loop l := l + 1; end loop;
  return l;
end $function$;

CREATE OR REPLACE FUNCTION public._pack_cap(p_level integer)
 RETURNS integer
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select least(10, 6 + greatest(0, p_level / 10));
$function$;

CREATE OR REPLACE FUNCTION public._period_key(p_kind text)
 RETURNS text
 LANGUAGE sql
 STABLE
AS $function$ select case when p_kind = 'weekly' then to_char(date_trunc('week', (now() at time zone 'utc')), 'IYYY-"W"IW') else to_char((now() at time zone 'utc'), 'YYYY-MM-DD') end; $function$;

CREATE OR REPLACE FUNCTION public._period_start(p_kind text)
 RETURNS timestamp with time zone
 LANGUAGE sql
 STABLE
AS $function$ select case when p_kind = 'weekly' then (date_trunc('week', (now() at time zone 'utc')) at time zone 'utc') else (date_trunc('day', (now() at time zone 'utc')) at time zone 'utc') end; $function$;

CREATE OR REPLACE FUNCTION public._pick(p_exp text, p_bucket text)
 RETURNS text
 LANGUAGE sql
AS $function$ select b.cards -> (floor(random() * jsonb_array_length(b.cards))::int) #>> '{}' from public.pool_buckets b where b.expansion = p_exp and b.bucket = p_bucket; $function$;

CREATE OR REPLACE FUNCTION public._quest_progress(p_uid uuid, p_kind text, p_metric text)
 RETURNS bigint
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_start timestamptz := public._period_start(p_kind); begin if p_metric = 'packs' then return (select count(*) from public.pack_claims where user_id = p_uid and drawn_at >= v_start); elsif p_metric = 'rare' then return (select count(*) from public.pack_claims pc, jsonb_array_elements(pc.cards) c where pc.user_id = p_uid and pc.drawn_at >= v_start and coalesce(array_position(array['common','uncommon','rare','doubleRare','mythic','ultraRare','illustrationRare','specialIllustrationRare','hyperRare','megaAttackRare'], public._rarity_for_bucket(c->>'bucket')), 0) >= 3); elsif p_metric = 'new' then return (select count(*) from public.inventory where user_id = p_uid and source = 'claimed' and first_seen >= v_start); elsif p_metric = 'dupes' then return (select coalesce(sum(qty),0) from public.recycle_log where user_id = p_uid and at >= v_start); end if; return 0; end $function$;

CREATE OR REPLACE FUNCTION public._rarity_for_bucket(p_bucket text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$ select case when p_bucket is null then 'common' when p_bucket in ('token','art','artCard') then 'art' when p_bucket in ('classicCollection','pikachuRare','futuristicRare','rgbRare','blackWhiteRare') then 'common' when p_bucket = 'specialIllustrationRare' then 'specialIllustrationRare' when p_bucket = 'illustrationRare' then 'illustrationRare' when p_bucket = 'ultraRare' then 'ultraRare' when p_bucket = 'hyperRare' then 'hyperRare' when p_bucket = 'megaAttackRare' then 'megaAttackRare' when p_bucket = 'doubleRare' then 'doubleRare' when p_bucket ilike '%mythic%' then 'mythic' when p_bucket ilike '%rare%' then 'rare' when p_bucket ilike '%uncommon%' then 'uncommon' else 'common' end; $function$;

CREATE OR REPLACE FUNCTION public._xp_for_rarity(p_rarity text)
 RETURNS integer
 LANGUAGE sql
 STABLE
AS $function$ select coalesce((select xp from public.xp_rarity where rarity = p_rarity), 1); $function$;

CREATE OR REPLACE FUNCTION public.atelier_claim(p_commission text, p_card_key text, p_grade text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_tier text; v_reward bigint; v_bal bigint; v_owned integer; begin if v_uid is null then raise exception 'not authenticated'; end if; if p_commission is null or p_commission !~ '^(elemental|astral|prismatic)-(basic|advanced|expert)$' then raise exception 'unknown commission'; end if; if p_card_key is null or length(p_card_key) > 80 then raise exception 'bad card'; end if; v_tier := split_part(p_commission, '-', 2); v_reward := case v_tier when 'expert' then 60 when 'advanced' then 25 else 10 end; select coalesce(sum(qty),0) into v_owned from public.inventory where user_id = v_uid and card_key = p_card_key and source = 'claimed'; if v_owned <= 0 then raise exception 'card not owned'; end if; insert into public.atelier_claims(user_id, commission, card_key, grade, reward) values (v_uid, p_commission, p_card_key, case when p_grade in ('C','B','A','S','R','X','Z') then p_grade end, v_reward) on conflict (user_id, commission, card_key) do nothing; if not found then return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance()); end if; insert into public.wallets(user_id, shards) values (v_uid, v_reward) on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now() returning shards into v_bal; insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, v_reward, 'atelier', v_bal); return jsonb_build_object('ok', true, 'already', false, 'reward', v_reward, 'shards', v_bal); end $function$;

CREATE OR REPLACE FUNCTION public.buy_listing(p_listing_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); l public.listings; v_bal bigint; v_fee bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; select * into l from public.listings where id = p_listing_id for update; if not found then raise exception 'listing not found'; end if; if l.status <> 'active' then raise exception 'listing is %', l.status; end if; if l.expires_at < now() then perform public.expire_listings(); raise exception 'listing expired'; end if; if l.seller_id = v_uid then raise exception 'cannot buy your own listing'; end if; v_fee := floor(l.price * 0.05); select shards into v_bal from public.wallets where user_id = v_uid for update; if coalesce(v_bal,0) < l.price then raise exception 'not enough shards'; end if; update public.wallets set shards = shards - l.price, updated_at = now() where user_id = v_uid; update public.wallets set shards = shards + (l.price - v_fee), updated_at = now() where user_id = l.seller_id; if not found then insert into public.wallets (user_id, shards) values (l.seller_id, l.price - v_fee); end if; update public.listings set status = 'sold' where id = l.id; insert into public.inventory (user_id, card_key, lang, finish, qty, source) values (v_uid, l.card_key, l.lang, l.finish, l.qty, 'purchase') on conflict (user_id, card_key, lang, finish) do update set qty = inventory.qty + l.qty; insert into public.trades_activity (kind, listing_id, buyer_id, seller_id, card_key, lang, finish, qty, price, fee) values ('sold', l.id, v_uid, l.seller_id, l.card_key, l.lang, l.finish, l.qty, l.price, v_fee); insert into public.notifications (user_id, kind, card_key, lang, finish, listing_id, price, fee) values (l.seller_id, 'sold', l.card_key, l.lang, l.finish, l.id, l.price, v_fee); insert into public.notifications (user_id, kind, card_key, lang, finish, listing_id, price, fee) values (v_uid, 'bought', l.card_key, l.lang, l.finish, l.id, l.price, 0); return jsonb_build_object('ok', true, 'paid', l.price, 'fee', v_fee, 'card_key', l.card_key); end $function$;

CREATE OR REPLACE FUNCTION public.buy_pack_open(p_booster text DEFAULT 'play'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_price int; v_opens int; v_bal bigint; v_left int; v_bonus int; v_at timestamptz; v_cap int; v_earned int; begin if v_uid is null then raise exception 'not authenticated'; end if; v_price := case when coalesce(p_booster,'play') = 'collector' then 300 else 150 end; v_opens := v_price / 150; update public.wallets set shards = shards - v_price, updated_at = now() where user_id = v_uid and shards >= v_price returning shards into v_bal; if not found then raise exception 'not enough shards'; end if; insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, -v_price, 'pack_open', v_bal); select f.free_left, f.bonus, f.accrued_at, f.cap into v_left, v_bonus, v_at, v_cap from public._bank_lock(v_uid) f; v_earned := floor(extract(epoch from (now() - v_at)) / 1200.0)::int; if v_earned > 0 then v_left := least(v_cap, v_left + v_earned); v_at := v_at + (v_earned * interval '1200 seconds'); end if; if v_left > v_cap then v_left := v_cap; end if; v_bonus := v_bonus + v_opens; update public.free_pack_bank set free_left = greatest(0, v_left), bonus = greatest(0, v_bonus), accrued_at = v_at, updated_at = now() where user_id = v_uid; return jsonb_build_object('balance', v_bal, 'left', greatest(0, v_left), 'bonus', greatest(0, v_bonus), 'cap', v_cap); end $function$;

CREATE OR REPLACE FUNCTION public.cancel_listing(p_listing_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); l public.listings; begin if v_uid is null then raise exception 'not authenticated'; end if; select * into l from public.listings where id = p_listing_id for update; if not found then raise exception 'listing not found'; end if; if l.seller_id <> v_uid then raise exception 'not your listing'; end if; if l.status <> 'active' then raise exception 'listing is %', l.status; end if; update public.listings set status = 'cancelled' where id = p_listing_id; insert into public.inventory (user_id, card_key, lang, finish, qty, source) values (v_uid, l.card_key, l.lang, l.finish, l.qty, 'claimed') on conflict (user_id, card_key, lang, finish) do update set qty = inventory.qty + excluded.qty; insert into public.trades_activity (kind, listing_id, seller_id, card_key, lang, finish, qty, price) values ('cancelled', l.id, v_uid, l.card_key, l.lang, l.finish, l.qty, l.price); return jsonb_build_object('ok', true); end $function$;

CREATE OR REPLACE FUNCTION public.claim_daily_login()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_today date := (now() at time zone 'utc')::date;
  v_reward bigint := 100;
  v_bal bigint;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;

  update public.daily_claims set claimed_on = v_today, updated_at = now()
   where user_id = v_uid and claimed_on <> v_today;
  if not found then
    insert into public.daily_claims (user_id, claimed_on) values (v_uid, v_today)
    on conflict (user_id) do nothing;
    if not found then
      return jsonb_build_object('claimed', false, 'reason', 'already', 'balance', public.wallet_balance());
    end if;
  end if;

  if not exists (select 1 from public.wallets where user_id = v_uid) then
    insert into public.wallets (user_id, shards) values (v_uid, 0);
  end if;
  update public.wallets set shards = shards + v_reward, updated_at = now()
   where user_id = v_uid returning shards into v_bal;
  insert into public.wallet_events (user_id, delta, reason, balance_after)
  values (v_uid, v_reward, 'daily_login', v_bal);

  return jsonb_build_object('claimed', true, 'amount', v_reward, 'balance', v_bal);
end $function$;

CREATE OR REPLACE FUNCTION public.claim_level_reward(p_level integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_xp bigint; v_lvl int; v_shards bigint; v_pack int; v_bal bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; if p_level is null or p_level < 2 then raise exception 'bad level'; end if; v_xp := coalesce((select xp from public.collector_progress where user_id = v_uid), 0); v_lvl := public._level_for_xp(v_xp); if p_level > v_lvl then raise exception 'level not reached'; end if; v_shards := 5 + (p_level / 3); if p_level % 5 = 0 then v_shards := v_shards + 25 + ((p_level / 5) - 1) * 10; end if; v_pack := case when p_level % 3 = 0 then 1 else 0 end; insert into public.level_claims(user_id, level, shards, bonus_pack) values (v_uid, p_level, v_shards, v_pack) on conflict (user_id, level) do nothing; if not found then return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance(), 'bonus_pack', 0); end if; insert into public.wallets(user_id, shards) values (v_uid, v_shards) on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now() returning shards into v_bal; insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, v_shards, 'level', v_bal); if v_pack = 1 then insert into public.free_pack_bank(user_id, free_left, bonus) values (v_uid, coalesce((select (profile->'packsLeft'->>'left')::int from public.profiles where id = v_uid), 6), 1) on conflict (user_id) do update set bonus = public.free_pack_bank.bonus + 1, updated_at = now(); end if; return jsonb_build_object('ok', true, 'already', false, 'reward', v_shards, 'shards', v_bal, 'bonus_pack', v_pack); end $function$;

CREATE OR REPLACE FUNCTION public.claim_pack(p_expansion text, p_lang text DEFAULT 'en'::text, p_booster text DEFAULT 'play'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_plan jsonb; v_slot jsonb; v_cards jsonb := '[]'::jsonb; v_claim uuid; v_id text; v_bucket text; v_fin text; v_opt_fin text; v_i int; v_j int; v_n int; v_r double precision; v_tot double precision; v_acc double precision; v_cost int; v_left int; v_bonus int; v_at timestamptz; v_cap int; v_earned int; v_from_free int; v_from_bonus int; v_seen text[] := '{}'; v_ok boolean; v_tries int; v_plan_price int; v_bal bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; v_cost := case when coalesce(p_booster,'play') = 'collector' then 2 else 1 end; select plan, price into v_plan, v_plan_price from public.pack_plans where expansion = p_expansion and booster = coalesce(p_booster,'play'); if v_plan is null then select plan, price into v_plan, v_plan_price from public.pack_plans where expansion = p_expansion and booster = 'play'; end if; if v_plan is null then raise exception 'expansion not open: %', p_expansion; end if; if coalesce(v_plan_price, 0) > 0 then update public.wallets set shards = shards - v_plan_price, updated_at = now() where user_id = v_uid and shards >= v_plan_price returning shards into v_bal; if not found then raise exception 'not enough shards'; end if; insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, -v_plan_price, 'weekly_pack', v_bal); select f.free_left, f.bonus, f.accrued_at, f.cap into v_left, v_bonus, v_at, v_cap from public._bank_lock(v_uid) f; else select f.free_left, f.bonus, f.accrued_at, f.cap into v_left, v_bonus, v_at, v_cap from public._bank_lock(v_uid) f; v_earned := floor(extract(epoch from (now() - v_at)) / 1200.0)::int; if v_earned > 0 then v_left := least(v_cap, v_left + v_earned); v_at := v_at + (v_earned * interval '1200 seconds'); end if; if v_left > v_cap then v_left := v_cap; end if; if coalesce(v_left,0) + coalesce(v_bonus,0) < v_cost then raise exception 'no free opens left'; end if; v_from_free := least(coalesce(v_left,0), v_cost); v_from_bonus := v_cost - v_from_free; update public.free_pack_bank set free_left = v_left - v_from_free, bonus = v_bonus - v_from_bonus, accrued_at = v_at, updated_at = now() where user_id = v_uid; end if; if p_lang is null or p_lang not in ('en','fr','de','es','it','pt','ja') then p_lang := 'en'; end if; for v_i in 0..jsonb_array_length(v_plan)-1 loop v_slot := v_plan->v_i; v_fin := coalesce(v_slot->>'finish','normal'); if (v_slot->>'kind') = 'fixed' then v_bucket := v_slot->>'bucket'; v_n := coalesce((v_slot->>'count')::int,1); for v_j in 1..v_n loop v_id := public._pick(p_expansion, v_bucket); if coalesce(v_slot->>'unique','false') = 'true' then v_tries := 0; while v_id is not null and coalesce(v_id = any(v_seen), false) and v_tries < 25 loop v_id := public._pick(p_expansion, v_bucket); v_tries := v_tries + 1; end loop; end if; v_ok := (v_id is not null) and coalesce(not (v_id = any(v_seen)), true); if v_ok then v_seen := v_seen || v_id; v_cards := v_cards || jsonb_build_array(jsonb_build_object('card_key',v_id,'bucket',v_bucket,'finish',v_fin,'lang',p_lang)); end if; end loop; else v_tot := 0; for v_j in 0..jsonb_array_length(v_slot->'options')-1 loop v_tot := v_tot + ((v_slot->'options'->v_j->>1))::double precision; end loop; v_r := random() * v_tot; v_acc := 0; v_bucket := null; v_opt_fin := null; for v_j in 0..jsonb_array_length(v_slot->'options')-1 loop v_acc := v_acc + ((v_slot->'options'->v_j->>1))::double precision; if v_bucket is null and v_r <= v_acc then v_bucket := v_slot->'options'->v_j->>0; v_opt_fin := coalesce(v_slot->'options'->v_j->>2, v_fin); end if; end loop; v_bucket := coalesce(v_bucket, v_slot->'options'->0->>0); v_opt_fin := coalesce(v_opt_fin, v_fin); v_id := public._pick(p_expansion, v_bucket); if coalesce(v_slot->>'unique','false') = 'true' then v_tries := 0; while v_id is not null and coalesce(v_id = any(v_seen), false) and v_tries < 25 loop v_id := public._pick(p_expansion, v_bucket); v_tries := v_tries + 1; end loop; end if; v_ok := (v_id is not null) and coalesce(not (v_id = any(v_seen)), true); if v_ok then v_seen := v_seen || v_id; v_cards := v_cards || jsonb_build_array(jsonb_build_object('card_key',v_id,'bucket',v_bucket,'finish',v_opt_fin,'lang',p_lang)); end if; end if; end loop; insert into public.pack_claims (user_id, expansion, seed, cards) values (v_uid, p_expansion, gen_random_uuid()::text, v_cards) returning id into v_claim; insert into public.inventory (user_id, card_key, lang, finish, qty, source) select v_uid, card_key, lang, finish, cnt, 'claimed' from (select c->>'card_key' as card_key, c->>'lang' as lang, coalesce(c->>'finish','normal') as finish, count(*) as cnt from jsonb_array_elements(v_cards) c group by 1,2,3) x on conflict (user_id, card_key, lang, finish) do update set qty = inventory.qty + excluded.qty; return jsonb_build_object('claim_id', v_claim, 'cards', v_cards, 'booster', coalesce(p_booster,'play'), 'opens_left', v_left - coalesce(v_from_free,0), 'bonus_left', v_bonus - coalesce(v_from_bonus,0), 'accrued_at', v_at, 'balance', v_bal); end $function$;

CREATE OR REPLACE FUNCTION public.claim_quest(p_kind text, p_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); d public.quest_defs; v_key text; v_prog bigint; v_bal bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; select * into d from public.quest_defs where kind = p_kind and id = p_id; if not found then raise exception 'unknown quest'; end if; v_key := public._period_key(p_kind); v_prog := public._quest_progress(v_uid, p_kind, d.metric); if v_prog < d.target then raise exception 'quest not complete'; end if; insert into public.quest_claims(user_id, kind, id, period_key, reward) values (v_uid, p_kind, p_id, v_key, d.reward) on conflict (user_id, kind, id, period_key) do nothing; if not found then return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance()); end if; insert into public.wallets(user_id, shards) values (v_uid, d.reward) on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now() returning shards into v_bal; insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, d.reward, 'quest', v_bal); return jsonb_build_object('ok', true, 'already', false, 'reward', d.reward, 'shards', v_bal); end $function$;

CREATE OR REPLACE FUNCTION public.claim_quest_bonus(p_kind text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_key text; v_need int; v_have int; v_bal bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; if p_kind not in ('daily','weekly') then raise exception 'bad quest kind'; end if; v_key := public._period_key(p_kind); select count(*) into v_need from public.quest_defs where kind = p_kind; select count(*) into v_have from public.quest_claims where user_id = v_uid and kind = p_kind and period_key = v_key and id <> '__bonus__'; if v_have < v_need then raise exception 'quests not all claimed'; end if; insert into public.quest_claims(user_id, kind, id, period_key, reward) values (v_uid, p_kind, '__bonus__', v_key, case when p_kind = 'weekly' then 250 else 0 end) on conflict (user_id, kind, id, period_key) do nothing; if not found then return jsonb_build_object('ok', true, 'already', true, 'shards', public.wallet_balance(), 'bonus_pack', 0); end if; if p_kind = 'weekly' then insert into public.wallets(user_id, shards) values (v_uid, 250) on conflict (user_id) do update set shards = public.wallets.shards + excluded.shards, updated_at = now() returning shards into v_bal; insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, 250, 'quest', v_bal); return jsonb_build_object('ok', true, 'already', false, 'reward', 250, 'shards', v_bal, 'bonus_pack', 0); end if; insert into public.free_pack_bank(user_id, free_left, bonus) values (v_uid, coalesce((select (profile->'packsLeft'->>'left')::int from public.profiles where id = v_uid), 6), 1) on conflict (user_id) do update set bonus = public.free_pack_bank.bonus + 1, updated_at = now(); return jsonb_build_object('ok', true, 'already', false, 'reward', 0, 'shards', public.wallet_balance(), 'bonus_pack', 1); end $function$;

CREATE OR REPLACE FUNCTION public.cosmetic_buy(p_item text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_uid uuid := auth.uid(); v_price integer; v_owned boolean; v_bal bigint; v_kind text;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  select price, kind into v_price, v_kind from public.cosmetic_items where id = p_item and active limit 1;
  if v_price is null then raise exception 'unknown item: %', p_item; end if;
  select exists(select 1 from public.cosmetic_owned where user_id = v_uid and item_id = p_item) into v_owned;
  if v_owned then
    select shards into v_bal from public.wallets where user_id = v_uid;
    return jsonb_build_object('ok', true, 'already_owned', true, 'balance', coalesce(v_bal,0));
  end if;
  update public.wallets set shards = shards - v_price, updated_at = now()
   where user_id = v_uid and shards >= v_price returning shards into v_bal;
  if v_bal is null then raise exception 'insufficient shards'; end if;
  insert into public.cosmetic_owned (user_id, item_id) values (v_uid, p_item);
  insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, -v_price, 'cosmetic:' || p_item, v_bal);
  return jsonb_build_object('ok', true, 'already_owned', false, 'balance', v_bal, 'kind', v_kind);
end $function$;

CREATE OR REPLACE FUNCTION public.cosmetic_catalogue()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select jsonb_build_object(
    'items', coalesce((select jsonb_agg(jsonb_build_object('id',i.id,'kind',i.kind,'slot',i.slot,'name_en',i.name_en,'name_fr',i.name_fr,'blurb_en',i.blurb_en,'blurb_fr',i.blurb_fr,'price',i.price,'payload',i.payload) order by i.sort) from public.cosmetic_items i where i.active), '[]'::jsonb),
    'owned', coalesce((select jsonb_agg(o.item_id) from public.cosmetic_owned o where o.user_id = auth.uid()), '[]'::jsonb),
    'balance', coalesce((select w.shards from public.wallets w where w.user_id = auth.uid()), 0)
  );
$function$;

CREATE OR REPLACE FUNCTION public.ensure_wallet()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ begin insert into public.wallets (user_id) values (new.id) on conflict (user_id) do nothing; return new; end $function$;

CREATE OR REPLACE FUNCTION public.expire_listings()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare r record; n integer := 0; begin for r in select * from public.listings where status = 'active' and expires_at < now() for update loop update public.listings set status = 'expired' where id = r.id; insert into public.inventory (user_id, card_key, lang, finish, qty, source) values (r.seller_id, r.card_key, r.lang, r.finish, r.qty, 'claimed') on conflict (user_id, card_key, lang, finish) do update set qty = inventory.qty + r.qty; insert into public.trades_activity (kind, listing_id, seller_id, card_key, lang, finish, qty, price) values ('expired', r.id, r.seller_id, r.card_key, r.lang, r.finish, r.qty, r.price); n := n + 1; end loop; return n; end $function$;

CREATE OR REPLACE FUNCTION public.free_pack_bank()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_uid uuid := auth.uid(); v_left int; v_bonus int; v_at timestamptz; v_cap int; v_earned int;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  select f.free_left, f.bonus, f.accrued_at, f.cap into v_left, v_bonus, v_at, v_cap from public._bank_lock(v_uid) f;
  v_earned := floor(extract(epoch from (now() - v_at)) / 1200.0)::int;
  if v_earned > 0 then
    v_left := least(v_cap, v_left + v_earned);
    v_at := v_at + (v_earned * interval '1200 seconds');
  end if;
  if v_left > v_cap then v_left := v_cap; end if;
  update public.free_pack_bank set free_left = greatest(0, v_left), bonus = greatest(0, v_bonus), accrued_at = v_at, updated_at = now() where user_id = v_uid;
  return jsonb_build_object('left', greatest(0, v_left), 'bonus', greatest(0, v_bonus), 'cap', v_cap, 'accrued_at', v_at);
end
$function$;

CREATE OR REPLACE FUNCTION public.leaderboard(p_limit integer DEFAULT 50)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  with base as (
    select p.id,
      coalesce(nullif(trim(p.profile->>'playerName'),''),'Collector') as name,
      coalesce((p.profile->'stats'->>'collectorXp')::bigint,0) as xp,
      coalesce((p.profile->'stats'->>'raresPulledTotal')::bigint,0) as rares,
      coalesce((p.profile->'stats'->>'packsOpenedTotal')::bigint,0) as packs,
      coalesce((p.profile->'stats'->>'collectionValue')::numeric,0) as val,
      nullif(p.profile->'avatar'->>'image','') as avatar,
      (select count(*) from jsonb_object_keys(coalesce(p.profile->'collection','{}'::jsonb))) as cards,
      (select count(*) from jsonb_object_keys(coalesce(p.profile->'stats'->'claimedBadges','{}'::jsonb))) as badges
    from public.profiles p
    where p.profile is not null
  ),
  act as (select * from base where packs > 0 or cards > 0),
  r as (
    select a.*,
      row_number() over (order by xp desc, cards desc, name asc) as rk_xp,
      row_number() over (order by cards desc, xp desc, name asc) as rk_cards,
      row_number() over (order by rares desc, xp desc, name asc) as rk_rares,
      row_number() over (order by badges desc, xp desc, name asc) as rk_badges,
      row_number() over (order by val desc, cards desc, name asc) as rk_value
    from act a
  )
  select jsonb_build_object(
    'total', (select count(*) from r),
    'me', jsonb_build_object(
      'xp', (select rk_xp from r where id = auth.uid()),
      'cards', (select rk_cards from r where id = auth.uid()),
      'rares', (select rk_rares from r where id = auth.uid()),
      'badges', (select rk_badges from r where id = auth.uid()),
      'value', (select rk_value from r where id = auth.uid())
    ),
    'boards', jsonb_build_object(
      'xp', (select coalesce(jsonb_agg(j order by o), '[]'::jsonb) from (select rk_xp o, jsonb_build_object('rank',rk_xp,'id',id,'name',name,'xp',xp,'cards',cards,'rares',rares,'badges',badges,'value',val,'avatar',avatar) j from r order by rk_xp limit p_limit) t),
      'cards', (select coalesce(jsonb_agg(j order by o), '[]'::jsonb) from (select rk_cards o, jsonb_build_object('rank',rk_cards,'id',id,'name',name,'xp',xp,'cards',cards,'rares',rares,'badges',badges,'value',val,'avatar',avatar) j from r order by rk_cards limit p_limit) t),
      'rares', (select coalesce(jsonb_agg(j order by o), '[]'::jsonb) from (select rk_rares o, jsonb_build_object('rank',rk_rares,'id',id,'name',name,'xp',xp,'cards',cards,'rares',rares,'badges',badges,'value',val,'avatar',avatar) j from r order by rk_rares limit p_limit) t),
      'badges', (select coalesce(jsonb_agg(j order by o), '[]'::jsonb) from (select rk_badges o, jsonb_build_object('rank',rk_badges,'id',id,'name',name,'xp',xp,'cards',cards,'rares',rares,'badges',badges,'value',val,'avatar',avatar) j from r order by rk_badges limit p_limit) t),
      'value', (select coalesce(jsonb_agg(j order by o), '[]'::jsonb) from (select rk_value o, jsonb_build_object('rank',rk_value,'id',id,'name',name,'xp',xp,'cards',cards,'rares',rares,'badges',badges,'value',val,'avatar',avatar) j from r order by rk_value limit p_limit) t)
    )
  );
$function$;

CREATE OR REPLACE FUNCTION public.list_card(p_card_key text, p_qty integer, p_price bigint, p_lang text DEFAULT 'en'::text, p_finish text DEFAULT 'normal'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_id uuid; v_have integer; begin if v_uid is null then raise exception 'not authenticated'; end if; if not public.trade_gate_ok(v_uid) then raise exception 'trading locked: open 20 packs first'; end if; if p_qty is null or p_qty < 1 or p_qty > 10 then raise exception 'qty must be 1..10'; end if; if p_price is null or p_price < 1 or p_price > 100000 then raise exception 'price out of range'; end if; perform public.expire_listings(); select qty into v_have from public.inventory where user_id = v_uid and card_key = p_card_key and lang = p_lang and finish = p_finish and source = 'claimed'; if coalesce(v_have,0) < p_qty then raise exception 'not enough tradeable copies'; end if; update public.inventory set qty = qty - p_qty where user_id = v_uid and card_key = p_card_key and lang = p_lang and finish = p_finish; insert into public.listings (seller_id, card_key, lang, finish, qty, price) values (v_uid, p_card_key, p_lang, p_finish, p_qty, p_price) returning id into v_id; insert into public.trades_activity (kind, listing_id, seller_id, card_key, lang, finish, qty, price) values ('listed', v_id, v_uid, p_card_key, p_lang, p_finish, p_qty, p_price); perform public.notify_wishlist(p_card_key, p_lang, p_price, v_uid); return v_id; end $function$;

CREATE OR REPLACE FUNCTION public.listings_fill_expansion()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$ begin if new.expansion is null then select b.expansion into new.expansion from public.pool_buckets b where b.cards ? new.card_key limit 1; end if; return new; end $function$;

CREATE OR REPLACE FUNCTION public.my_activity(p_limit integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); r jsonb; begin if v_uid is null then raise exception 'not authenticated'; end if; select coalesce(jsonb_agg(x), '[]'::jsonb) into r from ( select jsonb_build_object('kind', t.kind, 'at', t.at, 'card_key', t.card_key, 'lang', t.lang, 'finish', t.finish, 'qty', t.qty, 'price', t.price, 'fee', t.fee, 'buyer_id', t.buyer_id, 'seller_id', t.seller_id, 'side', case when t.seller_id = v_uid then 'sold' else 'bought' end, 'expansion', (select b.expansion from public.pool_buckets b where b.cards ? t.card_key limit 1)) as x from public.trades_activity t where t.seller_id = v_uid or t.buyer_id = v_uid order by t.at desc limit p_limit ) tt; return r; end $function$;

CREATE OR REPLACE FUNCTION public.my_inventory()
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select coalesce(jsonb_agg(jsonb_build_object('card_key', card_key, 'lang', lang, 'finish', finish, 'qty', qty)), '[]'::jsonb) from public.inventory where user_id = auth.uid() and qty > 0; $function$;

CREATE OR REPLACE FUNCTION public.my_inventory_sets()
 RETURNS text[]
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select coalesce(array_agg(distinct b.expansion), '{}') from public.inventory i join public.pool_buckets b on b.cards ? i.card_key where i.user_id = auth.uid() and i.qty > 0 $function$;

CREATE OR REPLACE FUNCTION public.notification_state()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); r jsonb; begin if v_uid is null then return null; end if; select jsonb_build_object('unread', count(*) filter (where not is_read), 'latest', max(created_at)) into r from public.notifications where user_id = v_uid; return r; end $function$;

CREATE OR REPLACE FUNCTION public.notify_wishlist(p_card_key text, p_lang text, p_price bigint, p_seller uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ begin insert into public.notifications (user_id, kind, card_key, lang, price) select w.user_id, 'wish_listed', p_card_key, p_lang, p_price from public.wishlist w where w.card_key = p_card_key and w.lang = p_lang and w.user_id <> p_seller and not exists ( select 1 from public.notifications n where n.user_id = w.user_id and n.kind = 'wish_listed' and n.card_key = p_card_key and n.lang = p_lang ); end $function$;

CREATE OR REPLACE FUNCTION public.progress_state()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_xp bigint := 0; begin if v_uid is null then raise exception 'not authenticated'; end if; select coalesce((select xp from public.collector_progress where user_id = v_uid), 0) into v_xp; return jsonb_build_object('xp', v_xp, 'level', public._level_for_xp(v_xp), 'claimed_levels', coalesce((select jsonb_agg(level order by level) from public.level_claims where user_id = v_uid), '[]'::jsonb)); end $function$;

CREATE OR REPLACE FUNCTION public.public_binder_cosmetics(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce(jsonb_object_agg(e.key, jsonb_build_object('cover', e.value->>'cover', 'theme', e.value->>'theme')), '{}'::jsonb)
  from public.profiles p, jsonb_each(coalesce(p.profile->'customBinders','{}'::jsonb)) e
  where p.id = p_user_id and coalesce((e.value->>'isPublic')::boolean, false);
$function$;

CREATE OR REPLACE FUNCTION public.public_profile(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  p public.profiles%rowtype;
  rec record; crec record;
  v_xp bigint; v_packs bigint; v_rares bigint; v_size bigint; v_badges bigint; v_minted bigint; v_total bigint;
  v_best text; exp text;
  v_feat jsonb := '[]'::jsonb;
  v_coll jsonb; v_trades jsonb; v_binders jsonb := '[]'::jsonb; v_bcards jsonb;
  v_comp jsonb := '{}'::jsonb; v_badge_ids jsonb := '[]'::jsonb; v_cos jsonb := '{}'::jsonb;
  v_visible boolean;
  order_arr text[] := array['C','B','A','S','R','X','Z'];
  g text;
begin
  select * into p from public.profiles where id = p_user_id;
  if not found then return null; end if;
  -- Public visibility. Absent means public: every card written before this
  -- switch was readable, and a silent flip would break every shared link.
  -- Only an explicit false hides it, and a hidden card never leaks the name
  -- or the id back to the visitor.
  v_visible := coalesce((p.profile->'visibility'->>'isPublic')::boolean, true);
  if not v_visible then return jsonb_build_object('hidden', true); end if;

  v_xp := coalesce((p.profile->'stats'->>'collectorXp')::bigint, 0);
  v_packs := coalesce((p.profile->'stats'->>'packsOpenedTotal')::bigint, 0);
  v_rares := coalesce((p.profile->'stats'->>'raresPulledTotal')::bigint, 0);
  select count(*) into v_size from jsonb_object_keys(coalesce(p.profile->'collection','{}'::jsonb));
  select count(*) into v_badges from jsonb_object_keys(coalesce(p.profile->'stats'->'claimedBadges','{}'::jsonb));
  select count(*) into v_minted from jsonb_object_keys(coalesce(p.profile->'mint'->'grades','{}'::jsonb));
  v_best := null;
  for g in select value from jsonb_each_text(coalesce(p.profile->'mint'->'grades','{}'::jsonb)) loop
    if g = any(order_arr) and (v_best is null or array_position(order_arr, g) > array_position(order_arr, v_best)) then v_best := g; end if;
  end loop;

  select coalesce(jsonb_object_agg(expansion, n), '{}'::jsonb) into v_coll from (
    select b.expansion, count(*) n
    from jsonb_object_keys(coalesce(p.profile->'collection','{}'::jsonb)) k
    join lateral (select expansion from public.pool_buckets where cards ? k limit 1) b on true
    group by b.expansion) t;

  -- Completion per set. Pool buckets are arrays, one row per bucket, so the
  -- set size is the SUM of their lengths. Owned comes from the collection
  -- projection above, so both halves of the fraction travel together.
  for rec in select key, value from jsonb_each_text(v_coll) loop
    select sum(jsonb_array_length(cards)) into v_total from public.pool_buckets where expansion = rec.key;
    v_comp := v_comp || jsonb_build_object(rec.key, jsonb_build_object('owned', rec.value::bigint, 'total', coalesce(v_total, 0)));
  end loop;

  -- Awarded badges, by id. The client owns the titles and the medal art, so
  -- the server ships ids only.
  select coalesce(jsonb_agg(k order by k), '[]'::jsonb) into v_badge_ids from (
    select k from jsonb_object_keys(coalesce(p.profile->'stats'->'claimedBadges','{}'::jsonb)) k order by k limit 80) z;

  -- Equipped cosmetics, with their payload. The visitor has no catalogue and
  -- does not own the item, so the ring colour and the banner art must come
  -- from here or a paid frame renders as nothing on a shared card.
  select coalesce(jsonb_object_agg(e.key, jsonb_build_object('id', e.value #>> '{}', 'payload', coalesce(ci.payload,'{}'::jsonb))), '{}'::jsonb)
  into v_cos
  from jsonb_each(coalesce(p.profile->'cosmetics'->'equipped','{}'::jsonb)) e
  left join public.cosmetic_items ci on ci.id = e.value #>> '{}';

  for rec in select f->>'k' as k, coalesce(f->>'lang','en') as lang, coalesce(f->>'finish','normal') as fin from jsonb_array_elements(coalesce(p.showcase->'featured','[]'::jsonb)) f loop
    select expansion into exp from public.pool_buckets where cards ? rec.k limit 1;
    v_feat := v_feat || jsonb_build_array(jsonb_build_object('k',rec.k,'lang',rec.lang,'finish',rec.fin,'expansion',exp,'grade', coalesce(p.profile->'mint'->'grades'->>rec.k, '')));
  end loop;

  for rec in select e.key as bid, e.value as bv from jsonb_each(coalesce(p.profile->'customBinders','{}'::jsonb)) e loop
    if coalesce((rec.bv->>'isPublic')::boolean, false) then
      v_bcards := '[]'::jsonb;
      for crec in select c as cid from jsonb_array_elements_text(coalesce(rec.bv->'cardIds','[]'::jsonb)) c loop
        select expansion into exp from public.pool_buckets where cards ? split_part(crec.cid, '::', 1) limit 1;
        v_bcards := v_bcards || jsonb_build_array(jsonb_build_object('k', crec.cid, 'expansion', exp));
      end loop;
      v_binders := v_binders || jsonb_build_array(jsonb_build_object('id', rec.bid, 'name', coalesce(rec.bv->>'name','Binder'), 'cards', v_bcards));
    end if;
  end loop;

  select coalesce(jsonb_agg(jsonb_build_object('at', at, 'kind', kind, 'card_key', card_key, 'lang', lang, 'finish', finish, 'qty', qty, 'price', price, 'fee', fee, 'side', case when seller_id = p.id then 'sold' else 'bought' end) order by at desc), '[]'::jsonb)
  into v_trades from (
    select at, kind, card_key, lang, finish, qty, price, fee, seller_id from public.trades_activity
    where seller_id = p.id or buyer_id = p.id order by at desc limit 10) z;

  return jsonb_build_object(
    'id', p.id,
    'name', coalesce(nullif(trim(p.profile->>'playerName'),''),'Collector'),
    'title', coalesce(p.profile->>'collectorTitle',''),
    'showcase', coalesce(p.showcase,'{}'::jsonb),
    'stats', jsonb_build_object('xp', v_xp, 'packsOpened', v_packs, 'collectionSize', v_size, 'raresPulled', v_rares, 'badgesEarned', v_badges, 'mintedCount', v_minted, 'bestGrade', v_best),
    'featured', v_feat,
    'binders', v_binders,
    'collection', v_coll,
    'completion', v_comp,
    'badges', v_badge_ids,
    'cosmetics', v_cos,
    'avatar', case when coalesce(p.profile->'avatar'->>'k','') <> '' then jsonb_build_object('k', p.profile->'avatar'->>'k', 'lang', coalesce(p.profile->'avatar'->>'lang','en'), 'image', coalesce(p.profile->'avatar'->>'image',''), 'expansion', (select expansion from public.pool_buckets where cards ? split_part(p.profile->'avatar'->>'k','::',1) limit 1)) else null end,
    'trades', v_trades);
end $function$;

CREATE OR REPLACE FUNCTION public.pullable_finishes(p_expansion text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare r jsonb := '{}'; v_slot jsonb; v_opt jsonb; v_b text; v_f text; v_card text; begin for v_slot in select jsonb_array_elements(plan) from public.pack_plans where expansion = p_expansion loop if (v_slot->>'kind') = 'fixed' then v_b := v_slot->>'bucket'; v_f := coalesce(v_slot->>'finish','nonfoil'); if v_b is not null and v_b <> 'none' then for v_card in select value::text from public.pool_buckets, jsonb_array_elements_text(cards) where expansion = p_expansion and bucket = v_b loop r := jsonb_set(r, ARRAY[v_card], coalesce(r->v_card,'[]'::jsonb) || to_jsonb(v_f), true); end loop; end if; else for v_opt in select jsonb_array_elements(v_slot->'options') loop v_b := v_opt->>0; v_f := coalesce(v_opt->>2, v_slot->>'finish', 'nonfoil'); if v_b is not null and v_b <> 'none' then for v_card in select value::text from public.pool_buckets, jsonb_array_elements_text(cards) where expansion = p_expansion and bucket = v_b loop r := jsonb_set(r, ARRAY[v_card], coalesce(r->v_card,'[]'::jsonb) || to_jsonb(v_f), true); end loop; end if; end loop; end if; end loop; return r; end $function$;

CREATE OR REPLACE FUNCTION public.quest_state()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_out jsonb := '{"daily": {}, "weekly": {}}'::jsonb; r record; begin if v_uid is null then raise exception 'not authenticated'; end if; for r in select kind, id, metric, target, reward from public.quest_defs order by kind, id loop v_out := jsonb_set(v_out, array[r.kind, r.id], jsonb_build_object('metric', r.metric, 'target', r.target, 'reward', r.reward, 'progress', public._quest_progress(v_uid, r.kind, r.metric), 'claimed', exists(select 1 from public.quest_claims where user_id = v_uid and kind = r.kind and id = r.id and period_key = public._period_key(r.kind)))); end loop; v_out := jsonb_set(v_out, array['daily','__bonus__'], jsonb_build_object('claimed', exists(select 1 from public.quest_claims where user_id = v_uid and kind = 'daily' and id = '__bonus__' and period_key = public._period_key('daily')))); v_out := jsonb_set(v_out, array['weekly','__bonus__'], jsonb_build_object('claimed', exists(select 1 from public.quest_claims where user_id = v_uid and kind = 'weekly' and id = '__bonus__' and period_key = public._period_key('weekly')))); return v_out; end $function$;

CREATE OR REPLACE FUNCTION public.recycle_copies(p_card_key text, p_qty integer, p_lang text DEFAULT 'en'::text, p_finish text DEFAULT 'normal'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_have integer; v_rate bigint; v_total bigint; v_new bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; if p_qty is null or p_qty < 1 or p_qty > 99 then raise exception 'bad qty'; end if; select qty into v_have from public.inventory where user_id = v_uid and card_key = p_card_key and lang = p_lang and finish = p_finish and source = 'claimed'; if coalesce(v_have,0) < p_qty then raise exception 'no such claimed copies'; end if; select r.shards into v_rate from public.pool_buckets b join public.recycle_rates r on r.bucket = b.bucket where b.cards ? p_card_key limit 1; if v_rate is null then raise exception 'no recycle rate for %', p_card_key; end if; update public.inventory set qty = qty - p_qty where user_id = v_uid and card_key = p_card_key and lang = p_lang and finish = p_finish; insert into public.recycle_log(user_id, qty) values (v_uid, p_qty); v_total := v_rate * p_qty; insert into public.wallets(user_id, shards) values (v_uid, v_total) on conflict (user_id) do update set shards = public.wallets.shards + v_total, updated_at = now() returning shards into v_new; insert into public.wallet_events(user_id, delta, reason, balance_after) values (v_uid, v_total, 'recycle', v_new); return jsonb_build_object('shards', v_new, 'earned', v_total, 'rate', v_rate); end $function$;

CREATE OR REPLACE FUNCTION public.seller_names(p_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare r jsonb := '{}'; v_id uuid; v_name text; begin for v_id, v_name in select p.id, coalesce(nullif(trim(p.profile->>'playerName'), ''), 'Collector') from public.profiles p where p.id = any(p_ids) loop r := jsonb_set(r, ARRAY[v_id::text], to_jsonb(v_name)); end loop; return r; end $function$;

CREATE OR REPLACE FUNCTION public.trade_gate_ok(p_uid uuid)
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select (select count(*) from public.pack_claims where user_id = p_uid) >= 20 or exists (select 1 from public.wallets where user_id = p_uid and migrated_at is not null); $function$;

CREATE OR REPLACE FUNCTION public.trade_gate_status()
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select jsonb_build_object('ok', public.trade_gate_ok(auth.uid()), 'packs', (select count(*) from public.pack_claims where user_id = auth.uid()), 'required', 20); $function$;

CREATE OR REPLACE FUNCTION public.trade_ping()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); r jsonb; begin if v_uid is null then return null; end if; select jsonb_build_object('at', at, 'kind', kind, 'side', case when seller_id = v_uid then 'sold' else 'bought' end, 'price', price, 'fee', fee, 'card_key', card_key) into r from public.trades_activity where seller_id = v_uid or buyer_id = v_uid order by at desc limit 1; return r; end $function$;

CREATE OR REPLACE FUNCTION public.unlock_expansion(p_expansion text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_cost bigint; v_new bigint; v_bal bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; if exists (select 1 from public.unlocks where user_id = v_uid and expansion = p_expansion) then select shards into v_bal from public.wallets where user_id = v_uid; return jsonb_build_object('ok', true, 'already', true, 'shards', coalesce(v_bal,0)); end if; select cost into v_cost from public.set_prices where expansion = p_expansion; if v_cost is null then raise exception 'unknown set: %', p_expansion; end if; if v_cost > 0 then update public.wallets set shards = shards - v_cost, updated_at = now() where user_id = v_uid and shards >= v_cost returning shards into v_new; if v_new is null then raise exception 'not enough shards'; end if; insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, -v_cost, 'unlock', v_new); end if; insert into public.unlocks (user_id, expansion, source) values (v_uid, p_expansion, case when v_cost = 0 then 'free' else 'purchase' end) on conflict do nothing; select shards into v_bal from public.wallets where user_id = v_uid; return jsonb_build_object('ok', true, 'shards', coalesce(v_bal,0), 'paid', v_cost); end $function$;

CREATE OR REPLACE FUNCTION public.wallet_balance()
 RETURNS bigint
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select coalesce((select shards from public.wallets where user_id = auth.uid()), 0); $function$;

CREATE OR REPLACE FUNCTION public.wallet_credit(p_amount bigint, p_reason text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_cap bigint; v_today bigint; v_new bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; if p_amount is null or p_amount <= 0 or p_amount > 500 then raise exception 'bad credit amount'; end if; select daily_cap into v_cap from public.wallet_caps where reason = p_reason; if v_cap is null then raise exception 'unknown reason %', p_reason; end if; select coalesce(sum(delta),0) into v_today from public.wallet_events where user_id = v_uid and delta > 0 and reason = p_reason and at > now() - interval '1 day'; if v_today + p_amount > v_cap then raise exception 'daily cap for % is %', p_reason, v_cap; end if; insert into public.wallets (user_id, shards) values (v_uid, p_amount) on conflict (user_id) do update set shards = public.wallets.shards + p_amount, updated_at = now() returning shards into v_new; insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, p_amount, p_reason, v_new); return v_new; end $function$;

CREATE OR REPLACE FUNCTION public.wallet_import(p_amount bigint)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_new bigint; v_cap bigint := 5000; begin if v_uid is null then raise exception 'not authenticated'; end if; if not exists (select 1 from public.wallets where user_id = v_uid) then insert into public.wallets (user_id, shards) values (v_uid, 0); end if; if exists (select 1 from public.wallets where user_id = v_uid and imported_at is not null) then return public.wallet_balance(); end if; if p_amount is null or p_amount <= 0 then update public.wallets set imported_at = coalesce(imported_at, now()), updated_at = now() where user_id = v_uid; return public.wallet_balance(); end if; update public.wallets set shards = shards + least(p_amount, v_cap), imported_at = now(), updated_at = now() where user_id = v_uid returning shards into v_new; insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, least(p_amount, v_cap), 'import', v_new); return v_new; end $function$;

CREATE OR REPLACE FUNCTION public.wallet_spend(p_amount bigint, p_reason text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ declare v_uid uuid := auth.uid(); v_bal bigint; v_new bigint; begin if v_uid is null then raise exception 'not authenticated'; end if; if p_amount is null or p_amount <= 0 then raise exception 'bad spend amount'; end if; select shards into v_bal from public.wallets where user_id = v_uid for update; if coalesce(v_bal,0) < p_amount then raise exception 'not enough shards'; end if; update public.wallets set shards = shards - p_amount, updated_at = now() where user_id = v_uid returning shards into v_new; insert into public.wallet_events (user_id, delta, reason, balance_after) values (v_uid, -p_amount, p_reason, v_new); return v_new; end $function$;

CREATE OR REPLACE FUNCTION public.wishlist_matches(p_card_key text, p_lang text)
 RETURNS TABLE(uid uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select distinct user_id from public.wishlist where card_key = p_card_key and (p_lang is null or lang = p_lang) $function$;


-- --------------------------------------------------------------- triggers
CREATE TRIGGER on_auth_user_created_wallet AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION ensure_wallet();
CREATE TRIGGER listings_fill_expansion_trg BEFORE INSERT ON public.listings FOR EACH ROW EXECUTE FUNCTION listings_fill_expansion();
CREATE TRIGGER pack_claims_award_xp AFTER INSERT ON public.pack_claims FOR EACH ROW EXECUTE FUNCTION _award_pack_xp();

-- ----------------------------------------------------------- function ACL
revoke execute on function public.wallet_credit(bigint, text) from authenticated;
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
revoke execute on function public.leaderboard(integer) from public;
grant execute on function public.leaderboard(integer) to anon, authenticated;
revoke execute on function public.public_binder_cosmetics(uuid) from public;
grant execute on function public.public_binder_cosmetics(uuid) to anon, authenticated;
revoke execute on function public.public_profile(uuid) from public;
grant execute on function public.public_profile(uuid) to anon, authenticated;
revoke execute on function public.seller_names(uuid[]) from public;
grant execute on function public.seller_names(uuid[]) to anon, authenticated;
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
revoke execute on function public._rarity_for_bucket(text) from public, anon, authenticated;
revoke execute on function public._xp_for_rarity(text) from public, anon, authenticated;
revoke execute on function public._period_start(text) from public, anon, authenticated;
revoke execute on function public._period_key(text) from public, anon, authenticated;
revoke execute on function public._quest_progress(uuid, text, text) from public, anon, authenticated;
revoke execute on function public._award_pack_xp() from public, anon, authenticated;

-- ================================================================ views
-- Owner-rights views; granted to service_role ONLY (never anon/authenticated).
create view public.economy_daily as
 SELECT (at AT TIME ZONE 'utc'::text)::date AS day,
    sum(CASE WHEN delta > 0 THEN delta ELSE 0::bigint END) AS minted,
    sum(CASE WHEN delta < 0 THEN - delta ELSE 0::bigint END) AS burned,
    sum(delta) AS net,
    count(*) AS events,
    count(DISTINCT user_id) AS players
   FROM public.wallet_events e
  GROUP BY ((at AT TIME ZONE 'utc'::text)::date);

create view public.economy_outliers as
 SELECT user_id,
    (at AT TIME ZONE 'utc'::text)::date AS day,
    sum(delta) AS minted,
    count(*) AS events
   FROM public.wallet_events e
  WHERE delta > 0
  GROUP BY user_id, ((at AT TIME ZONE 'utc'::text)::date)
 HAVING sum(delta) >= 500::numeric;

create view public.economy_reason_daily as
 SELECT (at AT TIME ZONE 'utc'::text)::date AS day,
    reason,
    sum(CASE WHEN delta > 0 THEN delta ELSE 0::bigint END) AS minted,
    sum(CASE WHEN delta < 0 THEN - delta ELSE 0::bigint END) AS burned,
    count(*) AS events
   FROM public.wallet_events e
  GROUP BY ((at AT TIME ZONE 'utc'::text)::date), reason;


-- ------------------------------------------------------------ table grants
-- service_role keeps its default full privileges on every table and the three
-- views. Client roles get ONLY these (everything else is RPC-only):
grant insert on public.feedback to anon, authenticated;
grant insert on public.reports to anon, authenticated;
grant insert on public.telemetry_events to anon, authenticated;
grant insert on public.feedback to anon;
grant select on public.profiles to anon;
grant select on public.inventory to authenticated;
grant select on public.listings to authenticated;
grant select, insert, update, delete on public.notifications to authenticated;
grant select on public.pack_claims to authenticated;
grant select on public.pack_plans to authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select on public.set_prices to authenticated;
grant select on public.trades_activity to authenticated;
grant select on public.unlocks to authenticated;
grant select on public.wallet_events to authenticated;
grant select on public.wallets to authenticated;
grant select, insert, update, delete on public.wishlist to authenticated;
