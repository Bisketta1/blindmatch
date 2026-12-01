-- Rolled back. Success: ERROR: SYSTEM_SENDER_PASSED
-- A cancel or lapse system line must never carry a single's id as sender.
do $$
declare
  j uuid := gen_random_uuid(); k uuid := gen_random_uuid(); e uuid := gen_random_uuid(); a uuid := gen_random_uuid();
  r jsonb; m1 uuid; p1 uuid; iv uuid; cnt int;
begin
  insert into auth.users (id, email, aud, role) select u, u::text || '@t.local', 'authenticated', 'authenticated' from unnest(array[j,k,e,a]) u;
  insert into profiles (id, first_name, birth_date, city, gender, looking_for, photos, matchable) values
    (j, 'Jon', '1998-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true), (k, 'Kas', '1997-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true),
    (e, 'Ell', '1998-02-02', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true), (a, 'Aa', '1998-05-05', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true);
  insert into friendships (requester, addressee, status) values (k, j, 'accepted'), (e, a, 'accepted');
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  perform swipe(j, a, 'yes');
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  r := swipe(a, j, 'yes'); m1 := (r->>'match_id')::uuid;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p1 := propose_date_v2(m1, now() + interval '3 days', 'Fika', 'Drottninggatan 1, Stockholm', null, false);
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform approve_date(p1);
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p1; perform respond_invite(iv, true);
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', a::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p1; perform respond_invite(iv, true);
  -- single j cancels
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  perform cancel_date(p1, 'sjuk');
  reset role;
  select count(*) into cnt from date_messages where proposal_id = p1 and kind = 'system' and sender_id in (j, a);
  if cnt <> 0 then raise exception 'FAIL 1: date chat system line names a single as sender'; end if;
  select count(*) into cnt from messages where match_id = m1 and kind = 'system' and sender_id in (j, a);
  if cnt <> 0 then raise exception 'FAIL 2: matchmaker chat system line names a single as sender'; end if;
  if (select count(*) from date_messages where proposal_id = p1 and kind = 'system') <> 1 then raise exception 'FAIL 3: expected one system line'; end if;
  raise exception 'SYSTEM_SENDER_PASSED';
end $$;
