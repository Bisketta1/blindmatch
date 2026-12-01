-- Rolled back. Success: ERROR: VOUCH_TESTS_PASSED
do $$
declare
  j uuid := gen_random_uuid(); k uuid := gen_random_uuid(); e uuid := gen_random_uuid(); x uuid := gen_random_uuid(); a uuid := gen_random_uuid();
  r jsonb; m1 uuid; p1 uuid; iv uuid; cnt int;
begin
  insert into auth.users (id, email, aud, role) select u, u::text || '@t.local', 'authenticated', 'authenticated' from unnest(array[j,k,e,x,a]) u;
  insert into profiles (id, first_name, birth_date, city, gender, looking_for, photos, matchable) values
    (j, 'Jon', '1998-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true), (k, 'Kas', '1997-01-01', 'Stockholm', 'man', '{}', '{a.jpg}', true),
    (e, 'Ell', '1998-02-02', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true), (x, 'Str', '1998-03-03', 'Stockholm', 'man', '{}', '{c.jpg}', true),
    (a, 'Aa', '1998-05-05', 'Stockholm', 'kvinna', '{}', '{b.jpg}', true);
  insert into friendships (requester, addressee, status) values (k, j, 'accepted'), (e, a, 'accepted');
  set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  perform swipe(j, a, 'yes');
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  r := swipe(a, j, 'yes'); m1 := (r->>'match_id')::uuid;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  p1 := propose_date_v2(m1, now() + interval '3 days', 'Fika', 'Drottninggatan 1, Stockholm', null, false);
  perform set_date_vouch(p1, 'Ni gillar båda sushi och långa promenader.');
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  begin perform set_date_vouch(p1, 'ab'); raise exception 'FAIL 1a too short';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  begin perform set_date_vouch(p1, repeat('x', 201)); raise exception 'FAIL 1b too long';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  begin perform set_date_vouch(p1, 'Hej hej hej'); raise exception 'FAIL 1c stranger';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  begin perform set_date_vouch(p1, 'Hej hej hej'); raise exception 'FAIL 1d single wrote';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; end;

  -- 2. singles see nothing before the invite is sent; matchmakers see it
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select count(*) into cnt from get_date_vouches(p1); if cnt <> 0 then raise exception 'FAIL 2a: single saw vouch on a draft'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', e, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', e::text, true);
  perform set_date_vouch(p1, 'Båda är nyfikna och lite blyga.');
  select count(*) into cnt from get_date_vouches(p1); if cnt <> 2 then raise exception 'FAIL 2b: matchmaker should see 2, got %', cnt; end if;
  perform approve_date(p1);
  -- 3. after the invite is sent, both singles see both vouches; strangers and a changed vouch behave
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select count(*) into cnt from get_date_vouches(p1); if cnt <> 2 then raise exception 'FAIL 3a: single should see 2, got %', cnt; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', a::text, true);
  select count(*) into cnt from get_date_vouches(p1); if cnt <> 2 then raise exception 'FAIL 3b: other single should see 2, got %', cnt; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', x, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', x::text, true);
  select count(*) into cnt from get_date_vouches(p1); if cnt <> 0 then raise exception 'FAIL 3c: stranger saw vouches'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', k, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', k::text, true);
  perform set_date_vouch(p1, 'Uppdaterat intyg från mig.');
  select count(*) into cnt from get_date_vouches(p1) where mine and body like 'Uppdaterat%'; if cnt <> 1 then raise exception 'FAIL 3d: update not applied'; end if;
  select count(*) into cnt from get_date_vouches(p1); if cnt <> 2 then raise exception 'FAIL 3e: update must not add a row'; end if;
  -- 4. cancelled date hides vouches from singles
  reset role; update date_proposals set status = 'cancelled' where id = p1; set local role authenticated;
  perform set_config('request.jwt.claims', json_build_object('sub', j, 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', j::text, true);
  select count(*) into cnt from get_date_vouches(p1); if cnt <> 0 then raise exception 'FAIL 4: single saw vouch on a cancelled date'; end if;
  raise exception 'VOUCH_TESTS_PASSED';
end $$;
