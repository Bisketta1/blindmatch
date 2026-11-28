-- Council 2026-11-28: several reserved dates per single (3 h gap, cap 3), cancel, private attendance answers.
-- No DROP/DELETE. Functions with unchanged signatures are replaced with CREATE OR REPLACE.

create table public.date_cancellations (
  id uuid primary key default gen_random_uuid(),
  proposal_id uuid not null references public.date_proposals(id) on delete cascade,
  cancelled_by uuid not null references public.profiles(id) on delete cascade,
  by_role text not null check (by_role in ('single', 'matchmaker')),
  reason text not null check (reason in ('sjuk', 'forhinder', 'andrat_mig', 'otrygg', 'annat')),
  late boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.date_cancellations enable row level security; -- no policies: nobody reads it from the client

create table public.date_attendance (
  proposal_id uuid not null references public.date_proposals(id) on delete cascade,
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  came boolean not null,
  created_at timestamptz not null default now(),
  primary key (proposal_id, reporter_id)
);
alter table public.date_attendance enable row level security; -- no policies: RPC only

-- A strike: the other single said "no" for a confirmed date, the accused did not cancel and sent no date-chat message that day.
create function private.no_show_strikes(p_single uuid) returns int
language sql stable security definer set search_path = public, pg_temp as $$
  select count(*)::int from date_attendance a
  join date_proposals d on d.id = a.proposal_id and d.status = 'confirmed' and d.starts_at > now() - interval '90 days'
  join matches m on m.id = d.match_id and p_single in (m.single_a, m.single_b)
  where a.came = false and a.reporter_id in (m.single_a, m.single_b) and a.reporter_id <> p_single
    and not exists (select 1 from date_messages x where x.proposal_id = d.id and x.sender_id = p_single and x.kind = 'text'
                    and x.created_at between d.starts_at - interval '6 hours' and d.starts_at + interval '6 hours');
$$;

-- 'gap' (< 3 h from another reserved date), 'cap' (too many reserved dates), 'near' (within 24 h, warning only) or null.
create function private.reserved_conflict(p_match uuid, p_starts timestamptz, p_exclude uuid) returns text
language plpgsql security definer set search_path = public, pg_temp as $$
declare s uuid; n int; cap int; near boolean := false;
begin
  for s in select x from (select single_a as x from matches where id = p_match union select single_b from matches where id = p_match) q order by x loop
    perform pg_advisory_xact_lock(hashtext('reserve' || s::text));
  end loop;
  for s in select single_a from matches where id = p_match union select single_b from matches where id = p_match loop
    if exists (select 1 from date_proposals d join matches m on m.id = d.match_id
               where d.id is distinct from p_exclude and d.status in ('sent', 'confirmed') and s in (m.single_a, m.single_b)
                 and abs(extract(epoch from d.starts_at - p_starts)) < 10800) then return 'gap'; end if;
    cap := case when private.no_show_strikes(s) >= 2 then 1 else 3 end;
    select count(*) into n from date_proposals d join matches m on m.id = d.match_id
      where d.id is distinct from p_exclude and d.status in ('sent', 'confirmed') and d.starts_at > now() and s in (m.single_a, m.single_b);
    if n >= cap then return 'cap'; end if;
    if exists (select 1 from date_proposals d join matches m on m.id = d.match_id
               where d.id is distinct from p_exclude and d.status in ('sent', 'confirmed') and s in (m.single_a, m.single_b)
                 and abs(extract(epoch from d.starts_at - p_starts)) < 86400) then near := true; end if;
  end loop;
  return case when near then 'near' end;
end $$;

-- Replaces the 0018 function (same name, so the 0018 insert trigger keeps working). Drafts (pending) reserve nothing.
create or replace function private.enforce_one_live_date() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare c text;
begin
  if new.status in ('sent', 'confirmed') and new.starts_at > now()
     and (tg_op = 'INSERT' or old.status is distinct from new.status or old.starts_at is distinct from new.starts_at) then
    c := private.reserved_conflict(new.match_id, new.starts_at, new.id);
    if c = 'gap' then raise exception 'date gap conflict'; end if;
    if c = 'cap' then raise exception 'date cap reached'; end if;
  end if;
  return new;
end $$;
create trigger date_proposals_reserve before update of status, starts_at on public.date_proposals
  for each row execute function private.enforce_one_live_date();

-- The old "resting" idea no longer applies.
create or replace function public.get_resting_matches() returns table (match_id uuid)
language sql stable security definer set search_path = public, pg_temp as $$ select null::uuid where false $$;

-- Matchmaker pre-check for the proposal form: 'ok', 'near', 'gap' or 'cap'. Never says who or where.
create function public.check_date_slot(p_match uuid, p_starts timestamptz) returns text
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if auth.uid() is null or not private.is_match_owner(p_match, auth.uid()) then raise exception 'not allowed'; end if;
  return coalesce(private.reserved_conflict(p_match, p_starts, null), 'ok');
end $$;

create function public.cancel_date(p_proposal uuid, p_reason text default 'annat') returns text
language plpgsql security definer set search_path = public, pg_temp as $$
declare me uuid := auth.uid(); d date_proposals%rowtype; m matches%rowtype; is_single boolean; is_mm boolean; why text;
begin
  if me is null then raise exception 'not authenticated'; end if;
  select * into d from date_proposals where id = p_proposal for update;
  if not found then raise exception 'no such date'; end if;
  select * into m from matches where id = d.match_id;
  is_single := me in (m.single_a, m.single_b);
  is_mm := private.is_match_owner(d.match_id, me);
  if d.status not in ('pending', 'sent', 'confirmed') then raise exception 'not open'; end if;
  if d.starts_at <= now() then raise exception 'date has started'; end if;
  if is_single then
    if d.status = 'pending' then raise exception 'not allowed'; end if;
  elsif is_mm then
    if d.status = 'confirmed' then raise exception 'not allowed'; end if;
  else
    raise exception 'not allowed';
  end if;
  why := case when p_reason in ('sjuk', 'forhinder', 'andrat_mig', 'otrygg', 'annat') then p_reason else 'annat' end;
  update date_proposals set status = 'cancelled' where id = d.id;
  update matches set status = 'active' where id = d.match_id and status = 'dated';
  insert into date_cancellations (proposal_id, cancelled_by, by_role, reason, late)
    values (d.id, me, case when is_single then 'single' else 'matchmaker' end, why, d.starts_at - now() < interval '24 hours');
  insert into messages (match_id, sender_id, body, kind) values (d.match_id, me, 'Dejten ' || private.fmt_time(d.starts_at) || ' är inställd.', 'system');
  if d.status <> 'pending' then
    insert into date_messages (proposal_id, sender_id, body, kind) values (d.id, me, 'Dejten är inställd.', 'system');
  end if;
  return 'cancelled';
end $$;

-- Same as get_my_dates_v2 plus dates cancelled in the last 2 days, so the other single is told "inställd" instead of it vanishing.
create function public.get_my_dates_v3()
returns table (invite_id uuid, status text, starts_at timestamptz, place text, address text, description text, double_date boolean,
               other_first_name text, clues jsonb, credit text, proposal_id uuid, proposal_status text, chat_open boolean)
language sql stable security definer set search_path = public, pg_temp as $$
  select i.id, i.status, d.starts_at, d.place, d.address, d.description, d.double_date, o.first_name,
    coalesce((select jsonb_agg(jsonb_build_object('prompt', pr.text_sv, 'answer', a.answer))
      from (select * from profile_answers where profile_id = o.id order by position limit 2) a
      join prompts pr on pr.id = a.prompt_id), '[]'::jsonb),
    (select string_agg(p.first_name, ' och ') from profiles p where p.id in (ca.matchmaker_id, cb.matchmaker_id)),
    d.id, d.status, private.date_chat_open(d.id)
  from date_invites i
  join date_proposals d on d.id = i.proposal_id
    and (d.status in ('sent', 'confirmed') or (d.status = 'cancelled' and d.starts_at > now() - interval '2 days'))
  join matches m on m.id = d.match_id
  join claims ca on ca.id = m.claim_a join claims cb on cb.id = m.claim_b
  join profiles o on o.id = case when m.single_a = i.single_id then m.single_b else m.single_a end
  where i.single_id = auth.uid()
  order by d.starts_at;
$$;

create function public.answer_attendance(p_proposal uuid, p_came boolean) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare me uuid := auth.uid(); d date_proposals%rowtype;
begin
  if me is null then raise exception 'not authenticated'; end if;
  select * into d from date_proposals where id = p_proposal and status = 'confirmed';
  if not found or not private.is_date_single(p_proposal, me) then raise exception 'not allowed'; end if;
  if now() < d.starts_at + interval '2 hours' or now() > d.starts_at + interval '7 days' then raise exception 'outside answer window'; end if;
  insert into date_attendance (proposal_id, reporter_id, came) values (p_proposal, me, p_came) on conflict do nothing;
end $$;

create function public.get_my_attendance(p_proposal uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select came from date_attendance where proposal_id = p_proposal and reporter_id = auth.uid();
$$;

revoke execute on function public.check_date_slot(uuid, timestamptz), public.cancel_date(uuid, text), public.get_my_dates_v3(),
  public.answer_attendance(uuid, boolean), public.get_my_attendance(uuid) from public, anon;
grant execute on function public.check_date_slot(uuid, timestamptz), public.cancel_date(uuid, text), public.get_my_dates_v3(),
  public.answer_attendance(uuid, boolean), public.get_my_attendance(uuid) to authenticated;
