-- Matchmaker vouch ("intyg"): one short sentence per matchmaker about why the two singles fit.
-- Singles see it only once the invite is sent (never before). Additive; no DROP/DELETE.
create table public.date_vouches (
  proposal_id uuid not null references public.date_proposals(id) on delete cascade,
  matchmaker_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 3 and 200),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (proposal_id, matchmaker_id)
);
alter table public.date_vouches enable row level security; -- no policies: RPC only

create function public.set_date_vouch(p_proposal uuid, p_body text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare me uuid := auth.uid(); d date_proposals%rowtype; b text := btrim(coalesce(p_body, ''));
begin
  if me is null then raise exception 'not authenticated'; end if;
  select * into d from date_proposals where id = p_proposal and status in ('pending', 'sent', 'confirmed') and starts_at > now();
  if not found or not private.is_match_owner(d.match_id, me) then raise exception 'not allowed'; end if;
  if char_length(b) < 3 or char_length(b) > 200 then raise exception 'vouch length'; end if;
  insert into date_vouches (proposal_id, matchmaker_id, body) values (p_proposal, me, b)
    on conflict (proposal_id, matchmaker_id) do update set body = excluded.body, updated_at = now();
end $$;

-- Matchmakers of the match always; the two singles only while the invite is open or the date confirmed.
create function public.get_date_vouches(p_proposal uuid) returns table (matchmaker_first_name text, body text, mine boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare me uuid := auth.uid(); d date_proposals%rowtype;
begin
  select * into d from date_proposals where id = p_proposal;
  if not found or me is null then return; end if;
  if not (private.is_match_owner(d.match_id, me)
          or (d.status in ('sent', 'confirmed') and private.is_date_single(p_proposal, me))) then return; end if;
  return query
    select p.first_name, v.body, v.matchmaker_id = me
    from date_vouches v join profiles p on p.id = v.matchmaker_id
    where v.proposal_id = p_proposal order by v.created_at;
end $$;

revoke execute on function public.set_date_vouch(uuid, text), public.get_date_vouches(uuid) from public, anon;
grant execute on function public.set_date_vouch(uuid, text), public.get_date_vouches(uuid) to authenticated;
