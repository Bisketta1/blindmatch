-- "Still on?" (council 2026-12-01 + market scan): 24 h before the date both singles are asked to confirm.
-- If neither confirms by 6 h before, the date lapses (cancelled, matchmakers get a system line). Dates made less than 24 h ahead skip the prompt.
-- No DROP/DELETE. Lazy: the lapse runs when someone opens the app (no cron needed).
alter table public.date_proposals add column time_set_at timestamptz not null default now();
alter table public.date_invites add column confirmed_at timestamptz;

create function private.touch_time_set() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.time_set_at is not distinct from old.time_set_at
     and ((old.status is distinct from new.status and new.status = 'confirmed') or old.starts_at is distinct from new.starts_at) then
    new.time_set_at := now();
    update date_invites set confirmed_at = null where proposal_id = new.id;
  end if;
  return new;
end $$;
create trigger date_proposals_time_set before update of status, starts_at on public.date_proposals
  for each row execute function private.touch_time_set();

create function public.confirm_still_on(p_proposal uuid) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare me uuid := auth.uid(); d date_proposals%rowtype;
begin
  if me is null then raise exception 'not authenticated'; end if;
  select * into d from date_proposals where id = p_proposal and status = 'confirmed';
  if not found or not private.is_date_single(p_proposal, me) then raise exception 'not allowed'; end if;
  if now() < d.starts_at - interval '24 hours' or now() >= d.starts_at then raise exception 'outside confirm window'; end if;
  update date_invites set confirmed_at = coalesce(confirmed_at, now()) where proposal_id = p_proposal and single_id = me;
end $$;

-- Lapse confirmed dates that needed a confirmation, are within 6 h of start, and where nobody confirmed.
create function public.lapse_unconfirmed_dates() returns int
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; n int := 0;
begin
  if auth.uid() is null then raise exception 'not authenticated'; end if;
  for r in
    select d.id, d.match_id, d.starts_at, m.single_a from date_proposals d join matches m on m.id = d.match_id
    where d.status = 'confirmed' and d.starts_at > now() and d.starts_at - interval '6 hours' <= now()
      and d.starts_at - d.time_set_at > interval '24 hours'
      and not exists (select 1 from date_invites i where i.proposal_id = d.id and i.confirmed_at is not null)
    for update of d skip locked
  loop
    update date_proposals set status = 'cancelled' where id = r.id;
    update matches set status = 'active' where id = r.match_id and status = 'dated';
    insert into messages (match_id, sender_id, body, kind) values (r.match_id, r.single_a, 'Dejten ' || private.fmt_time(r.starts_at) || ' är inställd eftersom ingen bekräftade.', 'system');
    insert into date_messages (proposal_id, sender_id, body, kind) values (r.id, r.single_a, 'Dejten är inställd eftersom ingen bekräftade.', 'system');
    n := n + 1;
  end loop;
  return n;
end $$;

-- v3 plus the confirmation state for the logged-in single.
create function public.get_my_dates_v4()
returns table (invite_id uuid, status text, starts_at timestamptz, place text, address text, description text, double_date boolean,
               other_first_name text, clues jsonb, credit text, proposal_id uuid, proposal_status text, chat_open boolean,
               needs_confirm boolean, i_confirmed boolean, other_confirmed boolean)
language sql stable security definer set search_path = public, pg_temp as $$
  select i.id, i.status, d.starts_at, d.place, d.address, d.description, d.double_date, o.first_name,
    coalesce((select jsonb_agg(jsonb_build_object('prompt', pr.text_sv, 'answer', a.answer))
      from (select * from profile_answers where profile_id = o.id order by position limit 2) a
      join prompts pr on pr.id = a.prompt_id), '[]'::jsonb),
    (select string_agg(p.first_name, ' och ') from profiles p where p.id in (ca.matchmaker_id, cb.matchmaker_id)),
    d.id, d.status, private.date_chat_open(d.id),
    (d.status = 'confirmed' and d.starts_at - d.time_set_at > interval '24 hours' and d.starts_at - interval '24 hours' <= now() and d.starts_at > now()),
    i.confirmed_at is not null,
    exists (select 1 from date_invites x where x.proposal_id = d.id and x.single_id <> i.single_id and x.confirmed_at is not null)
  from date_invites i
  join date_proposals d on d.id = i.proposal_id
    and (d.status in ('sent', 'confirmed') or (d.status = 'cancelled' and d.starts_at > now() - interval '2 days'))
  join matches m on m.id = d.match_id
  join claims ca on ca.id = m.claim_a join claims cb on cb.id = m.claim_b
  join profiles o on o.id = case when m.single_a = i.single_id then m.single_b else m.single_a end
  where i.single_id = auth.uid()
  order by d.starts_at;
$$;

revoke execute on function public.confirm_still_on(uuid), public.lapse_unconfirmed_dates(), public.get_my_dates_v4() from public, anon;
grant execute on function public.confirm_still_on(uuid), public.lapse_unconfirmed_dates(), public.get_my_dates_v4() to authenticated;
