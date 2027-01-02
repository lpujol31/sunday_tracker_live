-- =============================================================================
--  Sunday Tracker Live : note et pratique des sorties terminées
-- -----------------------------------------------------------------------------
--  La note générale et la pratique restent dans la table `rides` du téléphone.
--  Les deux fonctions du viewer les renvoient désormais dans `details`
--  {note, practice}, pour une sortie terminée, anciennes sorties comprises.
--  Le reste des deux fonctions est repris à l'identique.
--
--  Toute personne qui a le lien peut alors lire la note des sorties partagées.
--
--  Aucune table ni policy modifiée. Ré-exécutable. À coller dans l'éditeur SQL
--  Supabase.
-- =============================================================================

-- Réservée aux deux fonctions ci-dessous : aucun accès direct.
-- Le filtre sur la date évite de lire les tracés de toutes les sorties.
create or replace function public.shared_ride_details(
  p_user_id uuid, p_session_id text, p_started_at timestamptz)
returns jsonb
language sql stable security definer
set search_path = public
as $$
  select jsonb_build_object(
    'note', r.ride_json->>'note',
    'practice', r.ride_json->>'practice')
  from public.rides r
  where r.user_id = p_user_id
    and r.started_at between p_started_at - interval '1 day'
                         and p_started_at + interval '1 day'
    and r.ride_json->>'safetySessionId' = p_session_id
  order by r.started_at desc
  limit 1;
$$;

revoke all on function public.shared_ride_details(uuid, text, timestamptz)
  from public, anon, authenticated;

create or replace function public.get_live_session(p_share_code text)
returns jsonb
language sql security definer
set search_path = public
as $$
  select jsonb_build_object(
    'session', to_jsonb(s) - 'user_id',
    'details', case when s.status = 'finished'
      then public.shared_ride_details(s.user_id, s.id::text, s.started_at) end,
    'positions', coalesce((
      select jsonb_agg(to_jsonb(p))
      from (
        select latitude, longitude, altitude, created_at, battery_level
        from public.safety_positions
        where session_id = s.id
        order by created_at desc
        limit 2500
      ) p
    ), '[]'::jsonb)
  )
  from public.safety_sessions s
  where s.share_code = p_share_code
  limit 1;
$$;

create or replace function public.get_shared_ride(p_slug text, p_session_id text)
returns jsonb
language sql stable security definer
set search_path = public
as $$
  select jsonb_build_object(
    'session', to_jsonb(s) - 'user_id' - 'share_code',
    'details', case when s.status = 'finished'
      then public.shared_ride_details(s.user_id, s.id::text, s.started_at) end,
    'positions', coalesce((
      select jsonb_agg(to_jsonb(p))
      from (
        select latitude, longitude, altitude, created_at, battery_level
        from public.safety_positions
        where session_id = s.id
        order by created_at desc
        limit 2500
      ) p
    ), '[]'::jsonb)
  )
  from public.share_links l
  join public.safety_sessions s on s.user_id = l.user_id
  where l.slug = lower(trim(p_slug))
    and s.id::text = p_session_id
    and not s.hidden;
$$;

grant execute on function public.get_live_session(text)      to anon, authenticated;
grant execute on function public.get_shared_ride(text, text) to anon, authenticated;

notify pgrst, 'reload schema';

-- ── Vérification ─────────────────────────────────────────────────────────────
-- Attendu : fonctions = 3, acces_direct = false.
select
  (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname in ('shared_ride_details', 'get_live_session', 'get_shared_ride')) as fonctions,
  has_function_privilege('anon',
    'public.shared_ride_details(uuid, text, timestamptz)', 'execute')                  as acces_direct;
