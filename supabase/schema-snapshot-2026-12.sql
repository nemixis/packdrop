-- PackDrop live schema snapshot — project mpriuxbhdfgdtsfhvpxt, generated 2026-12-15
-- FROM THE LIVE CATALOG (pg_class / pg_attribute / pg_constraint / pg_indexes /
-- pg_policies), not from the migration files.
--
-- Covers: 22 tables, 45 constraints, 34 indexes, RLS + 17 policies, 5 sequences.
-- DOES NOT cover: the 36 function bodies (41 KB of SQL; names + args are in
-- SCHEMA.md) and no row data.
--
-- This is a map that can rebuild the tables — NOT a backup. Before launch run
--   ./scripts/backup.sh
-- and commit the schema dump it produces, then restore it once into a scratch
-- project. The function bodies only travel in that dump.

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

-- -------------------------------------------------------------- function ACL
-- See supabase/hardening-2026-12.sql and SCHEMA.md. Live state after 2026-12:
--   service_role only: wallet_credit, wallet_import
--   postgres/service_role only: _bank_lock, _level_for_xp, _pack_cap, _pick,
--     ensure_wallet, listings_fill_expansion, trade_gate_ok, wishlist_matches,
--     notification_state, notify_wishlist
--   anon + authenticated: leaderboard, public_profile, public_binder_cosmetics,
--     seller_names
--   authenticated only: everything else
