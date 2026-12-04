-- ============================================================================
-- Profile 2.0 — the public projection
--
-- The shared card needs four things the old projection did not return:
--   · the equipped cosmetics (a paid frame rendered as nothing for a visitor)
--   · the collector title
--   · owned/total per set (a completion figure needs both halves)
--   · an explicit visibility switch
--
-- Visibility defaults to PUBLIC when the key is absent: every card written
-- before this switch was readable, and silently flipping them to private would
-- break every link already shared. Only an explicit false hides it, and a
-- hidden card returns `{"hidden": true}` — no name, no id.
--
-- Re-runnable: CREATE OR REPLACE, no data migration.
-- ============================================================================

create or replace function public.public_profile(p_user_id uuid)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'public'
as $function$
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

  -- Completion per set. Pool buckets are arrays, one row per bucket, so the set
  -- size is the SUM of their lengths. Owned travels with it, so both halves of
  -- the fraction come from the same projection.
  for rec in select key, value from jsonb_each_text(v_coll) loop
    select sum(jsonb_array_length(cards)) into v_total from public.pool_buckets where expansion = rec.key;
    v_comp := v_comp || jsonb_build_object(rec.key, jsonb_build_object('owned', rec.value::bigint, 'total', coalesce(v_total, 0)));
  end loop;

  -- Awarded badges, by id: the client owns the titles and the medal art.
  select coalesce(jsonb_agg(k order by k), '[]'::jsonb) into v_badge_ids from (
    select k from jsonb_object_keys(coalesce(p.profile->'stats'->'claimedBadges','{}'::jsonb)) k order by k limit 80) z;

  -- Equipped cosmetics WITH their payload: the visitor owns nothing and has no
  -- catalogue, so a paid ring or banner must arrive painted.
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

-- anon must be able to open a shared card without an account.
grant execute on function public.public_profile(uuid) to anon, authenticated;
