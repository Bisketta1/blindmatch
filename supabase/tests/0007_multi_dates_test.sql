-- Rolled back. Success: ERROR: MULTI_DATE_TESTS_PASSED
do $$
declare
  j uuid := gen_random_uuid(); k uuid := gen_random_uuid(); e uuid := gen_random_uuid(); x uuid := gen_random_uuid();
  a uuid := gen_random_uuid(); b uuid := gen_random_uuid(); c uuid := gen_random_uuid(); d4 uuid := gen_random_uuid();
  r jsonb; m1 uuid; m2 uuid; m3 uuid; m4 uuid; p1 uuid; p2 uuid; p3 uuid; p4 uuid; p5 uuid; iv uuid; cnt int; res text; D timestamptz := now() + interval '3 days';
begin
  insert into auth.users (id, email, aud, role) select u, u::text || '@t.local', 'authenticated', 'authenticated' from unnest(array[j,k,e,x,a,b,c,d4]) u;
  insert into profiles (id, first_name, birth_date, city, gender, looking_for, photos, matchable) values
    (j, 'Jon', '1998-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true), (k, 'Kas', '1997-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true),
    (e, 'Ell', '1998-02-02', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true), (x, 'Str', '1998-03-03', 'Stockholm', 'man', '{}', '{c.jpg}', true),
    (a, 'Aa', '1998-05-05', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true), (b, 'Bb', '1998-06-06', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true),
    (c, 'Cc', '1998-07-07', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true), (d4, 'Dd', '1998-08-08', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true);
  insert into friendships (requester, addressee, status) values (k, j, 'accepted'), (e, a, 'accepted'), (e, b, 'accepted'), (e, c, 'accepted'), (e, d4, 'accepted');
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  perform swipe(j, a, 'yes'); perform swipe(j, b, 'yes'); perform swipe(j, c, 'yes'); perform swipe(j, d4, 'yes');
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  r := swipe(a, j, 'yes'); m1 := (r->>'match_id')::uuid; r := swipe(b, j, 'yes'); m2 := (r->>'match_id')::uuid;
  r := swipe(c, j, 'yes'); m3 := (r->>'match_id')::uuid; r := swipe(d4, j, 'yes'); m4 := (r->>'match_id')::uuid;
  if m1 is null or m2 is null or m3 is null or m4 is null then raise exception 'FAIL 0: four matches expected'; end if;

  -- 1. first date confirmed
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p1 := propose_date_v2(m1, D, 'Fika', 'Drottninggatan 1, Stockholm', null, false);
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform approve_date(p1);
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p1; perform respond_invite(iv, true);
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', a::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p1; perform respond_invite(iv, true);

  reset role; if (select status from date_proposals where id = p1) <> 'confirmed' then raise exception 'FAIL 1: not confirmed'; end if; set local role authenticated;

  -- 2. slot check and 2h59 gap blocked at approval
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  if check_date_slot(m2, D + interval '2 hours 59 minutes') <> 'gap' then raise exception 'FAIL 2a: slot should be gap'; end if;
  if check_date_slot(m2, D + interval '10 hours') <> 'near' then raise exception 'FAIL 2b: slot should be near'; end if;
  if check_date_slot(m2, D + interval '4 days') <> 'ok' then raise exception 'FAIL 2c: slot should be ok'; end if;
  p2 := propose_date_v2(m2, D + interval '2 hours 59 minutes', 'Bio', 'Sveavagen 2, Stockholm', null, false);
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  begin perform approve_date(p2); raise exception 'FAIL 2d: gap not blocked';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; if sqlerrm not like '%date gap conflict%' then raise exception 'FAIL 2e: wrong error %', sqlerrm; end if; end;
  -- matchmaker may withdraw a pending date; stranger may not
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  begin perform cancel_date(p2, 'annat'); raise exception 'FAIL 2f stranger cancelled';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;

  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  res := cancel_date(p2, 'annat');

  -- 3. exactly 3 h is allowed
  p2 := propose_date_v2(m2, D + interval '3 hours', 'Bio', 'Sveavagen 2, Stockholm', null, false);
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform approve_date(p2);
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p2; perform respond_invite(iv, true);
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', b::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p2; perform respond_invite(iv, true);

  reset role; if (select status from date_proposals where id = p2) <> 'confirmed' then raise exception 'FAIL 3: second date not confirmed'; end if; set local role authenticated;

  -- 4. third date ok, fourth hits the cap of 3
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p3 := propose_date_v2(m3, D + interval '6 hours', 'Fika', 'Drottninggatan 1, Stockholm', null, false);
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform approve_date(p3);
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p3; perform respond_invite(iv, true);
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', c::text, true);
  select invite_id into iv from get_my_dates_v2() where proposal_id = p3; perform respond_invite(iv, true);

  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p4 := propose_date_v2(m4, D + interval '9 hours', 'Pub', 'Kungsgatan 3, Stockholm', null, false);
  if check_date_slot(m4, D + interval '9 hours') <> 'cap' then raise exception 'FAIL 4a: slot should be cap'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  begin perform approve_date(p4); raise exception 'FAIL 4b: cap not enforced';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; if sqlerrm not like '%date cap reached%' then raise exception 'FAIL 4c: wrong error %', sqlerrm; end if; end;

  -- 5. cancel rules on a confirmed date
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  begin perform cancel_date(p3, 'sjuk'); raise exception 'FAIL 5a stranger cancelled';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  begin perform cancel_date(p3, 'sjuk'); raise exception 'FAIL 5b matchmaker cancelled confirmed date';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;

  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', c::text, true);
  res := cancel_date(p3, 'sjuk');
  if res <> 'cancelled' then raise exception 'FAIL 5c'; end if;
  begin perform cancel_date(p3, 'sjuk'); raise exception 'FAIL 5d: double cancel';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select count(*) into cnt from get_my_dates_v3() where proposal_id = p3 and proposal_status = 'cancelled';
  if cnt <> 1 then raise exception 'FAIL 5e: other single should see cancelled date, got %', cnt; end if;
  select count(*) into cnt from get_my_dates_v2() where proposal_id = p3; if cnt <> 0 then raise exception 'FAIL 5f: v2 should hide it'; end if;
  reset role; if (select status from matches where id = m3) <> 'active' then raise exception 'FAIL 5g: match not reopened'; end if;
  if (select count(*) from date_cancellations where proposal_id = p3 and reason = 'sjuk') <> 1 then raise exception 'FAIL 5h: cancellation not logged'; end if; set local role authenticated;

  -- 6. after the cancel the fourth date can be approved
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform approve_date(p4);

  -- 7. no-show strikes: two corroborated reports -> cap drops to 1
  reset role;
  update date_proposals set starts_at = now() - interval '3 days' where id = p1;
  update date_proposals set starts_at = now() - interval '5 days' where id = p2;
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  begin perform answer_attendance(p1, false); raise exception 'FAIL 7a: stranger answered';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', a::text, true);
  perform answer_attendance(p1, false); perform answer_attendance(p1, true);
  if get_my_attendance(p1) <> false then raise exception 'FAIL 7b: first answer should stick'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', b::text, true);
  perform answer_attendance(p2, false);
  reset role;
  if private.no_show_strikes(j) <> 2 then raise exception 'FAIL 7c: expected 2 strikes, got %', private.no_show_strikes(j); end if;
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p5 := propose_date_v2(m3, D + interval '30 days', 'Fika', 'Drottninggatan 1, Stockholm', null, false);
  if check_date_slot(m3, D + interval '30 days') <> 'cap' then raise exception 'FAIL 7e: strikes should lower cap'; end if;
  reset role;
  -- a message from the accused that day removes the strike
  insert into date_messages (proposal_id, sender_id, body, created_at) values (p2, j, 'hej', (select starts_at from date_proposals where id = p2));
  if private.no_show_strikes(j) <> 1 then raise exception 'FAIL 7d: chat activity should clear the strike'; end if;
  raise exception 'MULTI_DATE_TESTS_PASSED';
end $$;
