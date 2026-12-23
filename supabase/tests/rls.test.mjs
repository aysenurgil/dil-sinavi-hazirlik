// Runs the migration on an in-process Postgres and attacks it as a normal user would.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync } from 'node:fs';
import { randomUUID as uuid } from 'node:crypto';
import assert from 'node:assert/strict';

const db = new PGlite();
await db.exec(`create role anon; create role authenticated; create role service_role; create schema auth; grant usage on schema auth to anon, authenticated;
  create table auth.users (id uuid primary key);
  create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('app.uid', true), '')::uuid $$;
  alter default privileges in schema public grant all on tables to anon, authenticated;`); // mirrors Supabase defaults
const dir = new URL('../migrations/', import.meta.url);
for (const f of readdirSync(dir).sort()) await db.exec(readFileSync(new URL(f, dir), 'utf8'));
const [A, B] = [uuid(), uuid()];
await db.exec(`insert into auth.users values ('${A}'), ('${B}');
  insert into public.decks values ('saglik', 'YÖKDİL Sağlık', false), ('ielts', 'IELTS', true);
  insert into public.words (lemma, pos, meaning_tr, example_en, example_tr, source, status)
    select 'w' || g, 'n', 'x', 'x', 'x', 'test', case when g = 99 then 'draft' else 'published' end from generate_series(1, 100) g;
  insert into public.deck_words select case when id = 100 then 'ielts' else 'saglik' end, id, id from public.words;`);
const as = async (uid, role = 'authenticated') => { await db.exec(`reset role; select set_config('app.uid', '${uid ?? ''}', false); set role ${role};`); };
const q = async (s, p) => (await db.query(s, p)).rows;
const denied = (s, p, m = /permission denied|row-level security|not available|out of range|at most|not authenticated/) => assert.rejects(db.query(s, p), m, s);
const ev = (word_id, rating = 3, at = new Date()) => ({ id: uuid(), word_id, rating, kind: 'swipe', reviewed_at: at.toISOString() });
const submit = async e => (await q('select public.submit_reviews($1::jsonb) x', [JSON.stringify(e)]))[0].x;

await as(A);
await q(`insert into public.profiles (user_id) values ('${A}')`);
await denied(`insert into public.profiles (user_id) values ('${B}')`);
await as(B); await q(`insert into public.profiles (user_id) values ('${B}')`);
assert.equal((await q('select * from public.profiles')).length, 1, 'other profiles are hidden');
assert.equal((await q(`update public.profiles set daily_goal = 5 where user_id = '${A}' returning 1`).catch(() => [])).length, 0);

await as(A);
const words = await q('select id from public.words');
assert.equal(words.length, 98, 'draft and premium words are hidden');
for (const s of [`insert into public.weekly_xp (user_id, week_start, cohort, xp) values ('${A}', now()::date, 0, 99999)`, `insert into public.entitlements values ('${A}', now() + interval '1 year')`,
  `update public.words set lemma = 'x'`, `delete from public.review_events`, `insert into public.review_events values ('${uuid()}', '${A}', 1, 3, 'swipe', now(), now(), 999)`]) await denied(s);

const t0 = Date.now() - 60000, batch = [1, 2, 3, 4, 5].map((w, i) => ev(w, 3, new Date(t0 + i)));
assert.equal(await submit(batch), 10 + 10 + 20 + 20 + 30, 'combo XP is computed on the server');
assert.equal(await submit(batch), 0, 'replayed batch earns nothing');
assert.equal(await submit([ev(1)]), 0, 'same word earns once a day');
assert.equal(await submit([ev(6, 1)]), 2);
await denied('select public.submit_reviews($1::jsonb)', [JSON.stringify([ev(100)])]);
await denied('select public.submit_reviews($1::jsonb)', [JSON.stringify([ev(7, 3, new Date(Date.now() + 864e5))])]);
await denied('select public.submit_reviews($1::jsonb)', [JSON.stringify(Array.from({ length: 201 }, () => ev(7)))]);
await submit(Array.from({ length: 90 }, (_, i) => ev(i + 7, 3, new Date(t0 + i))));
assert.equal((await q('select xp from public.weekly_xp'))[0].xp, 1000, 'daily cap holds');

await as(B); await submit([ev(1)]);
assert.equal((await q('select * from public.review_events')).length, 1, 'other events are hidden');
await denied(`update public.profiles set nickname = 'Küfür'`);
const table = await q('select * from public.league_table()');
assert.deepEqual(table.map(r => [r.xp, r.is_me]), [[1000, false], [10, true]]);
assert.match(table[0].nickname, /^\p{L}+ \p{L}+ \d\d$/u, 'nickname is generated');
assert.notEqual(await q('select public.roll_nickname() n'), null);
assert.deepEqual(Object.keys(table[0]), ['place', 'nickname', 'xp', 'is_me', 'tier'], 'no user ids leak');

await as(null, 'anon');
for (const s of ['select * from public.words', 'select * from public.profiles', `select public.submit_reviews('[]')`, 'select * from public.league_table()', 'select public.delete_account()', 'select * from public.my_days()']) await denied(s);

await db.exec('reset role');

// Billing: only the service role may grant premium; replays and late events change nothing.
const bill = (id, at, user, until, from = '{}') => q('select public.apply_billing_event($1,$2,$3,$4,$5::uuid[]) ok', [id, at, user, until, from]).then(r => r[0].ok);
const T = m => new Date(Date.now() + m * 60000).toISOString();
await as(A); await denied(`select public.apply_billing_event('x', now(), '${A}', now() + interval '1 year')`);
await as(null, 'service_role');
assert.equal(await bill('e1', T(-10), A, T(1440)), true);
assert.equal(await bill('e1', T(-10), A, T(99999)), false, 'replayed billing event is ignored');
await bill('e0', T(-60), A, T(-59));
await db.exec('reset role');
await as(A); assert.equal((await q('select id from public.words')).length, 99, 'premium unlocks its deck');

await q(`insert into public.word_reports (word_id, reason) values (1, 'sentence')`);
await db.exec('reset role'); await as(null, 'service_role'); await bill('t1', T(0), B, null, `{${A}}`);
await as(B); assert.equal((await q('select id from public.words')).length, 99, 'a transferred purchase follows the new account');
await as(A); assert.equal((await q('select id from public.words')).length, 98, 'and leaves the old one');

// Card sync: newest wins, and a clock set in the future cannot lock a card.
const card = (at, reps) => q(`insert into public.card_states (user_id, word_id, due, stability, difficulty, state, reps, updated_at) values ('${A}', 1, now(), 3, 5, 2, ${reps}, '${at}')
  on conflict (user_id, word_id) do update set reps = excluded.reps, updated_at = excluded.updated_at`);
const reps = async () => (await q('select reps from public.card_states'))[0].reps;
await card(T(-5), 5); await card(T(-50), 1); assert.equal(await reps(), 5, 'older device loses');
await card(T(9999), 6); await new Promise(r => setTimeout(r, 5)); await card(T(9999), 7); assert.equal(await reps(), 7, 'future clock is clamped');
await denied(`insert into public.card_states (user_id, word_id, due, stability, difficulty, state) values ('${B}', 1, now(), 3, 5, 2)`);
assert.equal((await q('select * from public.my_days()'))[0].xp, 1000);

// Combo: one by one earns the same as one batch.
const mk = async () => { const id = uuid(); await db.exec(`reset role; insert into auth.users values ('${id}')`); await as(id); await q(`insert into public.profiles (user_id) values ('${id}')`); return id; };
await mk(); let single = 0; for (const e of [11, 12, 13, 14, 15].map((w, i) => ev(w, 3, new Date(t0 + i * 1000)))) single += await submit([e]);
assert.equal(single, 90, 'combo survives separate uploads');
await mk(); await submit([ev(11, 3, new Date(t0 - 3600e3)), ev(12, 3, new Date(t0 - 3600e3 + 1))]);
assert.equal(await submit([ev(13, 3, new Date(t0))]), 10, 'combo ends after a 30 minute break');

// League: groups hold 30; last week's top 3 rise, bottom 5 fall, and the answer never changes.
await db.exec(`reset role; truncate public.weekly_xp`);
const crowd = []; for (let i = 0; i < 31; i++) { const id = await mk(); await submit([ev(20 + i)]); crowd.push(id); }
await db.exec('reset role');
assert.deepEqual((await q('select cohort, count(*)::int n from public.weekly_xp group by 1 order by 1')).map(r => r.n), [30, 1]);
await db.exec(`update public.weekly_xp set week_start = week_start - 7, tier = 1`);
for (const [i, id] of crowd.entries()) await q(`update public.weekly_xp set xp = ${1000 - i} where user_id = '${id}'`);
const tier = async id => (await q(`select private.next_tier('${id}', private.this_week()) t`))[0].t;
assert.deepEqual([await tier(crowd[0]), await tier(crowd[2]), await tier(crowd[3]), await tier(crowd[24]), await tier(crowd[25]), await tier(crowd[29]), await tier(crowd[30])], [2, 2, 1, 1, 0, 0, 1]);
await as(crowd[0]); await submit([ev(60)]);
assert.equal((await q('select tier from public.league_table()'))[0].tier, 2, 'a promoted player starts in the higher league');
await q('update public.profiles set in_league = false'); assert.equal((await q('select * from public.league_table()')).length, 0, 'leaving the league hides it');

await as(A); await q('select public.delete_account()'); await db.exec('reset role');
assert.equal((await q(`select 1 from auth.users where id = '${B}'`)).length, 1, 'only the caller is deleted');
for (const t of ['profiles', 'review_events', 'weekly_xp', 'entitlements', 'card_states', 'favorites', 'word_reports'])
  assert.equal((await q(`select 1 from public.${t} where user_id = '${A}'`)).length, 0, `${t} is erased with the account`);
const open = await q(`select relname from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r' and not relrowsecurity`);
assert.equal(open.length, 0, 'RLS is on everywhere');
const loose = await q(`select proname from pg_proc where pronamespace in ('public'::regnamespace, 'private'::regnamespace) and prosecdef and not coalesce(proconfig::text like '%search_path%', false)`);
assert.equal(loose.length, 0, 'every definer function pins its search_path');
console.log('all database security checks passed');
