# Autopilot

## Update 2026-11-28 (user session, autopilot still stopped)
- Council 2026-11-28 (docs/council/2026-11-28-multi-dates-cancel-noshow.md): several reserved dates per single (3 h gap, cap 3), cancel, private attendance. Migration 0019 applied, SQL test 0007 passes. Replaces the one-live-date rule of 0018. UI done: cancel sheet, slot warnings in the proposal form, attendance card, Hinge-style profile, wheel ticks for every value passed, lock-in animation on the date tile. Not built: prepaid/refundable fees (money, owner's decision), stars.

- 2026-12-01: competitive-brief skill installed (~/.claude/skills), market scan in docs/market, council roadmap docs/council/2026-12-01-roadmap-from-market-scan.md. Built: public-venue hint, Still on? (0020, test 0008), matchmaker vouch (0021, test 0009). Before launch see the Contrarian list in the roadmap verdict.

## Council fix round 2026-12-10 (done)
Tab labels no longer clip (Swipa/Dejter), Matcher rows titled by the pair ("Wilma och Jonathan", "Chatt med Kassim"), chat messages kept when sending fails (both chats), load errors no longer wipe lists, busy/error feedback on Still on? and attendance, attendance asks by name and never re-asks on read errors, past dates show "Genomförd", hardcoded strings moved to sv.json, Chip/Btn/Sheet accessibility state, chat menu uses safe-area top, cancel-before-change checked, auth errors mapped to Swedish, send button is green. The "missing Maja-Jonathan match" was a mix-up between two different profiles named Maja, not a bug.
Open from the same review (not done): unread badges are red (consider green), Vänner button enabled with empty field + placeholder, date_messages system lines carry a matchmaker uuid as sender_id (low risk), lapse_unconfirmed_dates is a global lazy write, empty-state action button on Matcher, skeleton loaders.

## Remaining queue (next session starts here)
1. [done] Raw DB error text now mapped to Swedish copy via shared/lib/errors.ts (errorKey); sign-up auth errors still raw.
2. Matchmaker share link reusing the friend code (Expo Go deep links are awkward; low value until a real build exists).
3. Clue templates in Swedish (profile form), group dates (design spike only), positioning decision (anti-swipe vs loneliness) for the owner.
4. [done] Dead 0018 "Vilar tills vidare" UI removed (RPC kept, returns empty).
5. Pre-launch list (Contrarian, docs/council/2026-12-01-roadmap-from-market-scan.md): dev switches off, premium codes and demo-login review, hide test accounts/view-as, GDPR consent + lawyer/DPO view, server-side 18+, delete/export completeness, Swedish privacy policy, moderation route, get_advisors, RLS recheck.
Notes for the owner: Still on? lapses demo dates at T-6h unless a single confirms (use Byt profil inside the 24 h window); the test bot does not confirm.

## Morning summary (2026-11-27)
Done and pushed to main (all gates green: tsc, jest 14/14, web export):
- Reschedule by singles (migration 0015, SQL test 0003, UI in Dejter tab, system lines in chats).
- Date safety (migration 0016, SQL test 0004): share a date with one friend, check-ins, "Delat med dig" list, 112 notice.
- Chat after date confirmed (migration 0017, SQL test 0005): fixes the RLS error when matchmakers write after the date is confirmed.
- One live date per single (migration 0018, SQL test 0006, council verdict docs/council/2026-11-27-parallel-matches.md): matches rest, Matcher tab groups per matchmaker.
- HIG pass 1-5: type/spacing tokens, grouped lists (Matcher, Vanner), empty states, Reduce Motion, simpler status labels, tab renamed Matcher.
- Clues card on the date screen; theme is forest green on sage ivory (user choice), all colours in app/src/shared/theme.ts.

Not done (queue leftovers): "Mer" section (Premium/demo/test), stats hidden until a date happened, swipe counter only at <=3, hide double-date toggle, proposal form fold, privacy bullets, api.ts extraction per feature (stage 5), polish (countdown ring, skeletons), one shared chat per matchmaker pair (council option D).

Ask the user: pick an app name (docs/council/names.md); restart the Expo tunnel; delete old test data and turn off dev switches (demo_switch_for_everyone, date_chat_always_open) before a real launch; the raw database error text is still shown in a few places.

Status: STOPPED (2026-11-27 08:17 Stockholm; scheduled task disabled)
Stop time: 2026-11-27 08:00 (Europe/Stockholm). After that: disable the scheduled task, write the final summary here, set Status to STOPPED.
Wake-up: scheduled task trig_01AaaNL6mnMDRowLFDMG5R1L (name "blindmatch autopilot", every 2 h, Europe/Stockholm) resumes this session. Also stop immediately if the user writes "stoppa autopiloten".

## Mandate (from the user)
- Code to main plus additive database changes (see CLAUDE.md rule 4). No spending. No destructive database statements.
- Council decides product and design. Opus is the advisor. The user allowed changing every screen, including swipe, date card, date chat and quick replies.
- Apple Design (HIG) cleanup, clean folder structure so code is easy to find, more animations and finish.
- Priorities from the user: 1) singles can reschedule, 2) date safety (trusted friend, check-in, "jag vill gå"), 3) animations and finish. Not wanted now: push notifications, App Store preparation.
- The user wants name suggestions from the council. Do not rename the app until the user picks one.

## Queue (work top to bottom; verdict in docs/council/21-verdict-round3.md)
1. [done] Council round 3.
2. [done except stage 5 api extraction] Architecture migration, staged with gates: 0 baseline (tsc, jest, web export), 1 `@/` alias (tsconfig + jest moduleNameMapper), 2 shared/lib + theme + config + i18n, 3 shared/ui, 4 features (swipe, chat, dates, profile, matches, matchmaker, auth), 5 extract rpc calls into per-feature `api.ts` (one feature per commit, guard test), 6 move tests next to code, write docs/CODEMAP.md.
3. HIG token pass: type scale + spacing tokens in shared/theme.ts, 44 pt targets, button height 50, sheet grabber and radius, large titles on tab roots, tab rename Chattar -> Matcher, lists instead of cards for chats and friends, empty/error/loading states, Reduce Motion, status labels reduced to three, Premium/demo/test under "Mer", stats hidden until a date happened, swipe counter only at 3 or fewer, double-date toggle hidden, proposal form "Lägg till detaljer" fold, privacy bullets.
4. [done] Reschedule feature (migration 0015+, SQL test, UI in dates tab, system lines in both chats).
5. Date safety feature (migration, SQL test, UI: share with friend, check-ins, "Behöver du gå?", "Delat med dig" list on Friends).
6. Polish: calm countdown ring, restrained motion system, skeletons.
7. Names are saved in docs/council/names.md. Ask the user in the morning.
8. Final: update CODEMAP, write the morning summary at the top of this file.

## Log (newest first)
- 2026-11-27 01:45: reschedule feature done (migration 0015 applied, SQL test passes, UI in Dejter tab, system lines in both chats, states checked in a browser with mocked answers). Next: safety feature.
- 2026-11-27 00:40: architecture migration done through stage 4 (shared/ + features/ folders, @/ alias, tests colocated, CODEMAP.md). Gates green. Stage 5 (api.ts extraction) deferred behind the features. Next: reschedule.
- 2026-11-27 00:00: council round 3 done and saved (docs/council/21-verdict-round3.md, names.md). Starting architecture migration.
- 2026-11-26 23:30: autopilot set up.
- 2026-11-26 safety feature done (migration 0016 applied without DELETE, SQL test passes, UI in Dejter and Friends tabs; old rows just stop showing, purge needs user approval). Next: HIG token pass.
- 2026-11-26 night: user (asleep, cannot answer prompts) granted standing permission to answer YES to any approval prompt as long as it costs no money. Still never touch `prinskassim@gmail.com` destructively, never commit secrets, no paid services. Test-data cleanup (old demo rows, safety share purge) may now be done with care, listing what was removed in this log.
- 2026-11-27 00:25: HIG pass step 1: type/spacing tokens in theme.ts, H1 34/41, Muted 15/21, tab Chattar renamed Matcher. Next: large-title screens, lists instead of cards for chats/friends, empty states, Reduce Motion, Mer section, status labels.
- 2026-11-27 02:30: HIG pass step 2: ListGroup/ListRow, Matcher tab is now a list. Next: friends list rows, empty states, Reduce Motion, Mer section, status labels.
- 2026-11-27 04:30: HIG pass step 3: Reduce Motion respected (shake, match overlay, quick-reply flight). Next: friends list rows, empty states, Mer section, status labels.
- 2026-11-27 06:30: HIG pass step 4: EmptyState component on Matcher, Dejter and Friends tabs. Next (if time): friends list rows, Mer section, status labels, api.ts extraction. Final summary due at the 08:00 stop.
- 2026-11-27 07:00: HIG pass step 5: Vänner tab is a grouped list with an action sheet (profile/report/block); date status labels reduced to Väntar / Bekräftad / Inte av. Remaining: Mer section, api.ts extraction.
- 2026-11-27 07:10: user feedback: clues were oddly placed -> now a soft orange 'Några ledtrådar' card under the date card (small question, serif answer). Theme shifted to a warmer orange (#BA3F0A primary, #FFF8F1 bg, #FFEBD9 soft), contrast re-checked (>= 4.5). All colours stay in theme.ts, easy to tune or revert.
- 2026-11-27 07:20: user asked for a colour change and picked green: forest green #2B6A4A on sage-ivory #F7FAF4 (contrast checked). Expo tunnel restarted for the user: exp://c-bisketta-g6lyvp-mwymgv4oed3beanw.on.expo.app (dies after 2 h).
- 2026-11-27 07:58: user bug (screenshot): sending in the matchmaker chat gave 'violates row-level security policy for messages'. Cause: after the date is confirmed the match status is 'dated' and the insert policy only allowed 'active'. Fix: migration 0017 adds a second permissive INSERT policy for 'dated' (no DROP), test supabase/tests/0005_chat_dated_test.sql passes. Singles still cannot write.
- 2026-11-27 08:10: user question 'three yes-pairs for the same single' -> council verdict docs/council/2026-11-27-parallel-matches.md. Built: migration 0018 (trigger: a single has at most one live date; get_resting_matches RPC), SQL test 0006 passes, Matcher tab groups matches per other matchmaker ('Ella, 3 forslag') and marks resting ones 'Vilar tills vidare', neutral error copy when proposing. Future: one shared chat per matchmaker pair (option D proper).
