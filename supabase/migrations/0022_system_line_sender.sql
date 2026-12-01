-- System lines about a cancelled date must not carry a single's id as sender (it would reveal who cancelled).
-- Same signatures (CREATE OR REPLACE); the sender is now the matchmaker who owns claim A.
create or replace function public.cancel_date(p_proposal uuid, p_reason text default 'annat') returns text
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
  insert into messages (match_id, sender_id, body, kind) values (d.match_id, (select matchmaker_id from claims where id = m.claim_a), 'Dejten ' || private.fmt_time(d.starts_at) || ' är inställd.', 'system');
  if d.status <> 'pending' then
    insert into date_messages (proposal_id, sender_id, body, kind) values (d.id, (select matchmaker_id from claims where id = m.claim_a), 'Dejten är inställd.', 'system');
  end if;
  return 'cancelled';
end $$;

create or replace function public.lapse_unconfirmed_dates() returns int
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; n int := 0;
begin
  if auth.uid() is null then raise exception 'not authenticated'; end if;
  for r in
    select d.id, d.match_id, d.starts_at, (select matchmaker_id from claims where id = m.claim_a) as sender from date_proposals d join matches m on m.id = d.match_id
    where d.status = 'confirmed' and d.starts_at > now() and d.starts_at - interval '6 hours' <= now()
      and d.starts_at - d.time_set_at > interval '24 hours'
      and not exists (select 1 from date_invites i where i.proposal_id = d.id and i.confirmed_at is not null)
    for update of d skip locked
  loop
    update date_proposals set status = 'cancelled' where id = r.id;
    update matches set status = 'active' where id = r.match_id and status = 'dated';
    insert into messages (match_id, sender_id, body, kind) values (r.match_id, r.sender, 'Dejten ' || private.fmt_time(r.starts_at) || ' är inställd eftersom ingen bekräftade.', 'system');
    insert into date_messages (proposal_id, sender_id, body, kind) values (r.id, r.sender, 'Dejten är inställd eftersom ingen bekräftade.', 'system');
    n := n + 1;
  end loop;
  return n;
end $$;
