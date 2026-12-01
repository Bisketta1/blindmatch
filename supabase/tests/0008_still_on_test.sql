-- Rolled back. Success: ERROR: STILL_ON_TESTS_PASSED
do $$
declare
  j uuid := gen_random_uuid(); j2 uuid := gen_random_uuid(); k uuid := gen_random_uuid(); e uuid := gen_random_uuid(); x uuid := gen_random_uuid();
  a uuid := gen_random_uuid(); b uuid := gen_random_uuid();
  r jsonb; m1 uuid; m2 uuid; p1 uuid; p2 uuid; iv uuid; cnt int; n int; rec record;
begin
  insert into auth.users (id, email, aud, role) select u, u::text || '@t.local', 'authenticated', 'authenticated' from unnest(array[j,j2,k,e,x,a,b]) u;
  insert into profiles (id, first_name, birth_date, city, gender, looking_for, photos, matchable) values
    (j, 'Jon', '1998-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true), (j2, 'Jim', '1998-01-02', 'Stockholm', 'man', '{}', '{a.jpg}', true),
    (k, 'Kas', '1997-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true), (e, 'Ell', '1998-02-02', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true),
    (x, 'Str', '1998-03-03', 'Stockholm', 'man', '{}', '{c.jpg}', true), (a, 'Aa', '1998-05-05', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true),
    (b, 'Bb', '1998-06-06', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true);
  insert into friendships (requester, addressee, status) values (k, j, 'accepted'), (k, j2, 'accepted'), (e, a, 'accepted'), (e, b, 'accepted');
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  perform swipe(j, a, 'yes'); perform swipe(j2, b, 'yes');
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  r := swipe(a, j, 'yes'); m1 := (r->>'match_id')::uuid; r := swipe(b, j2, 'yes'); m2 := (r->>'match_id')::uuid;
  if m1 is null or m2 is null then raise exception 'FAIL 0: matches expected'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p1 := propose_date_v2(m1, now() + interval '3 days', 'Fika', 'Drottninggatan 1, Stockholm', null, false);
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform approve_date(p1);
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p1; perform respond_invite(iv, true);
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', a::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p1; perform respond_invite(iv, true);
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p2 := propose_date_v2(m2, now() + interval '5 hours', 'Fika', 'Drottninggatan 1, Stockholm', null, false);
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform approve_date(p2);
  perform set_config('request.jwt.claims', json_build_object('sub', j2, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j2::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p2; perform respond_invite(iv, true);
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', b::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p2; perform respond_invite(iv, true);

  -- 1. a date made less than 24 h ahead skips the prompt and never lapses
  perform set_config('request.jwt.claims', json_build_object('sub', j2, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j2::text, true);
  select needs_confirm into rec from get_my_dates_v4() where proposal_id = p2;
  if rec.needs_confirm then raise exception 'FAIL 1a: short-notice date should not need confirm'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  n := lapse_unconfirmed_dates();
  reset role; if (select status from date_proposals where id = p2) <> 'confirmed' then raise exception 'FAIL 1b: short-notice date lapsed'; end if; set local role authenticated;

  -- 2. a date made days ahead that is now within 24 h needs confirm; one confirmation keeps it
  reset role;
  update date_proposals set starts_at = now() + interval '20 hours', time_set_at = now() - interval '3 days' where id = p1;
  update date_proposals set starts_at = now() + interval '5 hours', time_set_at = now() - interval '3 days' where id = p2;
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select needs_confirm, i_confirmed, other_confirmed into rec from get_my_dates_v4() where proposal_id = p1;
  if not rec.needs_confirm or rec.i_confirmed or rec.other_confirmed then raise exception 'FAIL 2a: expected ask state, got %', rec; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  begin perform confirm_still_on(p1); raise exception 'FAIL 2b stranger confirmed';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;

  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', a::text, true);
  perform confirm_still_on(p1);
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select i_confirmed, other_confirmed into rec from get_my_dates_v4() where proposal_id = p1;
  if rec.i_confirmed or not rec.other_confirmed then raise exception 'FAIL 2c: other confirmation not visible, got %', rec; end if;
  n := lapse_unconfirmed_dates();
  if n <> 1 then raise exception 'FAIL 2e: expected only the unconfirmed date to lapse, got %', n; end if;
  reset role; if (select status from date_proposals where id = p1) <> 'confirmed' then raise exception 'FAIL 2d: confirmed date lapsed'; end if; set local role authenticated;

  -- 3. (the unconfirmed date lapsed in step 2): lapses, match reopens, both chats get a system line
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  n := lapse_unconfirmed_dates();
  if n <> 0 then raise exception 'FAIL 3a: second run should lapse nothing, got %', n; end if;
  reset role;
  if (select status from date_proposals where id = p2) <> 'cancelled' then raise exception 'FAIL 3b: not cancelled'; end if;
  if (select status from matches where id = m2) <> 'active' then raise exception 'FAIL 3c: match not reopened'; end if;
  if (select count(*) from messages where match_id = m2 and kind = 'system' and body like '%ingen bekräftade%') <> 1 then raise exception 'FAIL 3d: no system line'; end if;
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', b::text, true);
  if not exists (select 1 from get_my_dates_v4() where proposal_id = p2 and proposal_status = 'cancelled') then raise exception 'FAIL 3e: single should see the cancelled date'; end if;

  -- 4. reschedule resets confirmations
  reset role;
  update date_proposals set starts_at = now() + interval '22 hours' where id = p1;
  if (select count(*) from date_invites where proposal_id = p1 and confirmed_at is not null) <> 0 then raise exception 'FAIL 4: confirmations not reset'; end if;
  raise exception 'STILL_ON_TESTS_PASSED';
end $$;
