-- Weekly POP Series 3–6: pool buckets + pack plans
--
-- Why this file exists
-- --------------------
-- The client seeds `SERVER_PULL_EXPANSIONS` with every set it knows (POP 1–6
-- included) because `pack_plans` is deny-all to anon and to the client, so
-- `refreshOpenSets()` can never learn the truth and keeps the seeded list.
-- POP 1 and POP 2 had rows; POP 3, 4, 5 and 6 did not. claim_pack() therefore
-- raised `expansion not open: pop3`, the client fell back to its own generator
-- (cards marked `legacy`), and the next hydrateClaims() reset every entry from
-- `my_inventory` — which never had a row for those cards — and deleted them.
-- A tester opened the week's set (POP 3: weeks anchored 2026-11-16) and saw a
-- full reveal, no cards in the collection, and nothing at all after a reload.
-- Because claim_pack is the only thing that charges the weekly price, the pack
-- was also opened for free.
--
-- Bucket content is the app's own classification (pools[code].main.<rarity>),
-- and it reproduces the existing pop1/pop2 rows exactly — proof the shape is
-- right: rare = 7 cards, uncommon = 5, common = 5.
--
-- Prices are the ones the client displays (WEEKLY_META.packCost, derived by
-- scripts/set-values.js as capped set value / packs to finish). The charge and
-- the confirm dialog must be the same number.

insert into public.pool_buckets (expansion, bucket, cards) values
  ('pop3','common',   '["pop3-12","pop3-13","pop3-14","pop3-15","pop3-16"]'),
  ('pop3','uncommon', '["pop3-7","pop3-8","pop3-9","pop3-10","pop3-11"]'),
  ('pop3','rare',     '["pop3-1","pop3-2","pop3-3","pop3-4","pop3-5","pop3-6","pop3-17"]'),
  ('pop4','common',   '["pop4-11","pop4-12","pop4-13","pop4-14","pop4-15","pop4-16"]'),
  ('pop4','uncommon', '["pop4-6","pop4-7","pop4-8","pop4-9","pop4-10"]'),
  ('pop4','rare',     '["pop4-1","pop4-2","pop4-3","pop4-4","pop4-5","pop4-17"]'),
  ('pop5','common',   '["pop5-10","pop5-11","pop5-12","pop5-13","pop5-14","pop5-15"]'),
  ('pop5','uncommon', '["pop5-5","pop5-6","pop5-7","pop5-8","pop5-9"]'),
  ('pop5','rare',     '["pop5-1","pop5-2","pop5-3","pop5-4","pop5-16","pop5-17"]'),
  ('pop6','common',   '["pop6-11","pop6-12","pop6-13","pop6-14","pop6-15","pop6-16","pop6-17"]'),
  ('pop6','uncommon', '["pop6-6","pop6-7","pop6-8","pop6-9","pop6-10"]'),
  ('pop6','rare',     '["pop6-1","pop6-2","pop6-3","pop6-4","pop6-5"]')
on conflict (expansion, bucket) do update set cards = excluded.cards;

-- 3 commons + 2 uncommons (unique within the pack) + one foil rare — the same
-- plan pop1/pop2 use, and the same shape generatePopsPlayBooster() deals.
insert into public.pack_plans (expansion, booster, plan, price, updated_at) values
  ('pop3','play','[{"kind":"fixed","bucket":"common","count":3,"finish":"normal","unique":true},{"kind":"fixed","bucket":"uncommon","count":2,"finish":"normal","unique":true},{"kind":"fixed","bucket":"rare","count":1,"finish":"foil","unique":true}]'::jsonb, 330, now()),
  ('pop4','play','[{"kind":"fixed","bucket":"common","count":3,"finish":"normal","unique":true},{"kind":"fixed","bucket":"uncommon","count":2,"finish":"normal","unique":true},{"kind":"fixed","bucket":"rare","count":1,"finish":"foil","unique":true}]'::jsonb, 305, now()),
  ('pop5','play','[{"kind":"fixed","bucket":"common","count":3,"finish":"normal","unique":true},{"kind":"fixed","bucket":"uncommon","count":2,"finish":"normal","unique":true},{"kind":"fixed","bucket":"rare","count":1,"finish":"foil","unique":true}]'::jsonb, 360, now()),
  ('pop6','play','[{"kind":"fixed","bucket":"common","count":3,"finish":"normal","unique":true},{"kind":"fixed","bucket":"uncommon","count":2,"finish":"normal","unique":true},{"kind":"fixed","bucket":"rare","count":1,"finish":"foil","unique":true}]'::jsonb, 225, now())
on conflict (expansion, booster) do update set plan = excluded.plan, price = excluded.price, updated_at = now();

-- Applied to project mpriuxbhdfgdtsfhvpxt on 2026-12-03 (12 buckets + 4 plans).
-- Verify: select public._pick('pop3','rare') returns a pop3-* id, and
--   select expansion, price from public.pack_plans where expansion like 'pop%';
-- should list pop1 260, pop2 260, pop3 330, pop4 305, pop5 360, pop6 225.
--
-- Also aligned in the same pass: pop2's plan still carried its PROVISIONAL
-- price of 260 after its feed was derived (WEEKLY_META says 225, and the
-- confirm dialog quotes that), so the server was over-charging a set players
-- already own by 35 shards per booster. 260 -> 225, one row. The 8 pop2
-- claims already made at 260 were not refunded: that is a call for you, and
-- the sums are 8 x 35 = 280 shards across those claims.
