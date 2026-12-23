-- Sync, league weeks, generated nicknames, account deletion and billing.

-- ---------- Nicknames ----------
-- Nicknames are generated, never typed, so no free text from one user ever reaches another.
create function private.random_nickname() returns text
language sql volatile set search_path = '' as $$
  select (array['Sakin','Meraklı','Çalışkan','Neşeli','Kararlı','Dikkatli','Hızlı','Sabırlı','Bilge','Cesur','Parlak','Kutup'])[1 + floor(random() * 12)::int]
      || ' ' ||
         (array['Penguen','Fok','Balina','Martı','Tilki','Baykuş','Kaplumbağa','Yunus','Sincap','Leylek','Ayı','Geyik'])[1 + floor(random() * 12)::int]
      || ' ' || (10 + floor(random() * 90))::int;
$$;

drop policy "own profile insert" on public.profiles;
revoke insert, update on public.profiles from authenticated;
alter table public.profiles drop constraint profiles_nickname_check;
alter table public.profiles add constraint profiles_nickname_check check (char_length(nickname) between 2 and 30);
alter table public.profiles alter column nickname set default private.random_nickname();
alter table public.profiles add column in_league boolean not null default true;
alter table public.profiles drop column deck_id;
alter table public.profiles add column exam text check (exam in ('yds', 'yokdil_saglik', 'yokdil_fen', 'yokdil_sosyal', 'etep', 'toefl', 'pte', 'ielts'));
alter table public.profiles add constraint exam_date_sane check (exam_date between date '2026-01-01' and date '2100-01-01');
create policy "own profile insert" on public.profiles for insert to authenticated with check (user_id = (select auth.uid()));
grant insert (user_id, exam, exam_date, daily_goal, in_league), update (exam, exam_date, daily_goal, in_league) on public.profiles to authenticated;

create function public.roll_nickname() returns text
language sql volatile security definer set search_path = '' as $$
  update public.profiles set nickname = private.random_nickname() where user_id = (select auth.uid()) returning nickname;
$$;

-- ---------- Card sync ----------
alter table public.card_states add column last_review timestamptz;
alter table public.card_states add constraint card_values_sane check (stability between 0 and 40000 and difficulty between 0 and 10 and reps >= 0 and lapses >= 0);

-- Newest write wins; an old device can never overwrite newer progress, and a wrong clock cannot lock a card.
create function private.keep_newest_card() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := least(new.updated_at, now());
  if tg_op = 'UPDATE' and new.updated_at <= old.updated_at then return null; end if;
  return new;
end;
$$;
create trigger keep_newest_card before insert or update on public.card_states
  for each row execute function private.keep_newest_card();

-- One row per study day, so a new phone can rebuild the streak and charts.
create function public.my_days() returns table (day date, words integer, xp integer)
language sql stable security definer set search_path = '' as $$
  select (r.reviewed_at at time zone 'Europe/Istanbul')::date, count(distinct r.word_id)::int, sum(r.xp)::int
  from public.review_events r where r.user_id = (select auth.uid())
  group by 1 order by 1 desc limit 800;
$$;

-- ---------- League ----------
alter table public.weekly_xp add column tier smallint not null default 0 check (tier between 0 and 3);
alter table public.weekly_xp alter column cohort drop default;

create function private.this_week() returns date
language sql stable set search_path = '' as $$ select date_trunc('week', now() at time zone 'Europe/Istanbul')::date $$;

-- A finished week never changes, so next week's tier can be worked out whenever it is needed:
-- no scheduled job, and running it twice gives the same answer.
create function private.next_tier(p_user uuid, p_week date) returns smallint
language sql stable security definer set search_path = '' as $$
  with last as (
    select w.* from public.weekly_xp w where w.user_id = p_user and w.week_start < p_week order by w.week_start desc limit 1),
  ranked as (
    select w.user_id, rank() over (order by w.xp desc) as place, count(*) over () as members
    from public.weekly_xp w
    join last l on l.week_start = w.week_start and l.tier = w.tier and l.cohort = w.cohort
    join public.profiles p on p.user_id = w.user_id and p.in_league)
  select coalesce((
    select case when r.place <= 3 and r.members >= 5 then least(l.tier + 1, 3)
                when r.members >= 10 and r.place > r.members - 5 then greatest(l.tier - 1, 0)
                else l.tier end
    from last l left join ranked r on r.user_id = p_user), 0)::smallint;
$$;

create function private.add_weekly_xp(p_user uuid, p_xp integer) returns void
language plpgsql security definer set search_path = '' as $$
declare
  wk date := private.this_week();
  t smallint;
  c integer;
begin
  update public.weekly_xp set xp = xp + p_xp where user_id = p_user and week_start = wk;
  if found then return; end if;
  t := private.next_tier(p_user, wk);
  perform pg_advisory_xact_lock(hashtextextended('league' || wk || t, 0));
  select g.cohort into c from (select w.cohort, count(*) as n from public.weekly_xp w
    where w.week_start = wk and w.tier = t group by w.cohort) g where g.n < 30 order by g.cohort limit 1;
  if c is null then
    select coalesce(max(w.cohort) + 1, 0) into c from public.weekly_xp w where w.week_start = wk and w.tier = t;
  end if;
  insert into public.weekly_xp (user_id, week_start, tier, cohort, xp) values (p_user, wk, t, c, p_xp);
end;
$$;

drop index if exists public.weekly_xp_week_start_cohort_xp_idx;
create index weekly_xp_board on public.weekly_xp (week_start, tier, cohort, xp desc);

drop function public.league_table();
create function public.league_table() returns table (place bigint, nickname text, xp integer, is_me boolean, tier smallint)
language sql stable security definer set search_path = '' as $$
  with me as (
    select w.week_start, w.tier, w.cohort from public.weekly_xp w
    join public.profiles p on p.user_id = w.user_id and p.in_league
    where w.user_id = (select auth.uid()) and w.week_start = private.this_week())
  select rank() over (order by w.xp desc), p.nickname, w.xp, w.user_id = (select auth.uid()), w.tier
  from public.weekly_xp w
  join me on me.week_start = w.week_start and me.tier = w.tier and me.cohort = w.cohort
  join public.profiles p on p.user_id = w.user_id and p.in_league
  order by w.xp desc limit 40;
$$;

-- ---------- XP ----------
-- Same rules as before, plus: a combo survives between two uploads (gap of at most 30 minutes),
-- so sending cards one by one earns exactly what one big batch earns.
create or replace function public.submit_reviews(events jsonb) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  daily_cap constant integer := 1000;
  uid uuid := (select auth.uid());
  day_start timestamptz := date_trunc('day', now() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
  ev record;
  prev record;
  combo integer := 0;
  last_at timestamptz;
  gain integer;
  gained integer := 0;
  today integer;
begin
  if uid is null then raise exception 'not authenticated' using errcode = '42501'; end if;
  if jsonb_typeof(events) is distinct from 'array' or jsonb_array_length(events) > 200 then
    raise exception 'events must be an array of at most 200 items' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(uid::text, 0));
  select coalesce(sum(r.xp), 0) into today from public.review_events r where r.user_id = uid and r.received_at >= day_start;

  for prev in
    select r.rating, r.reviewed_at from public.review_events r where r.user_id = uid
    order by r.received_at desc, r.reviewed_at desc, r.id desc limit 10
  loop
    exit when prev.rating < 3 or (last_at is not null and last_at - prev.reviewed_at > interval '30 minutes');
    combo := combo + 1;
    last_at := prev.reviewed_at;
  end loop;
  select max(r.reviewed_at) into last_at from (select reviewed_at from public.review_events
    where user_id = uid order by received_at desc, reviewed_at desc limit 1) r;

  for ev in
    select * from jsonb_to_recordset(events) as e(id uuid, word_id bigint, rating smallint, kind text, reviewed_at timestamptz)
    order by e.reviewed_at, e.id
  loop
    if ev.reviewed_at is null or ev.reviewed_at > now() + interval '5 minutes' or ev.reviewed_at < now() - interval '30 days' then
      raise exception 'reviewed_at out of range' using errcode = '22023';
    end if;
    if not private.can_read_word(ev.word_id) then
      raise exception 'word not available' using errcode = '42501';
    end if;
    continue when exists (select 1 from public.review_events r where r.id = ev.id);

    if ev.rating < 3 then combo := 0;
    elsif last_at is not null and ev.reviewed_at - last_at > interval '30 minutes' then combo := 1;
    else combo := combo + 1;
    end if;
    last_at := ev.reviewed_at;

    if exists (select 1 from public.review_events r
               where r.user_id = uid and r.word_id = ev.word_id and r.received_at >= day_start) then
      gain := 0;
    elsif ev.rating >= 3 then
      gain := 10 * case when combo >= 10 then 5 when combo >= 5 then 3 when combo >= 3 then 2 else 1 end;
    else
      gain := 2;
    end if;
    gain := least(gain, greatest(0, daily_cap - today - gained));

    insert into public.review_events (id, user_id, word_id, rating, kind, reviewed_at, xp)
    values (ev.id, uid, ev.word_id, ev.rating, ev.kind, ev.reviewed_at, gain);
    gained := gained + gain;
  end loop;

  if gained > 0 then perform private.add_weekly_xp(uid, gained); end if;
  return gained;
end;
$$;

-- ---------- Account ----------
create function public.delete_account() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if (select auth.uid()) is null then raise exception 'not authenticated' using errcode = '42501'; end if;
  delete from auth.users where id = (select auth.uid());
end;
$$;

-- ---------- Billing ----------
-- Written only by the revenuecat-webhook function through the service role.
create table private.billing_events (id text primary key, received_at timestamptz not null default now());
alter table public.entitlements add column changed_at timestamptz not null default 'epoch';

create function public.apply_billing_event(p_id text, p_at timestamptz, p_user uuid, p_until timestamptz, p_from uuid[] default '{}')
returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  insert into private.billing_events (id) values (p_id) on conflict do nothing;
  if not found then return false; end if;
  if cardinality(p_from) > 0 then -- the purchase moved to another account
    select max(e.premium_until) into p_until from public.entitlements e where e.user_id = any (p_from);
    update public.entitlements set premium_until = p_at, changed_at = p_at where user_id = any (p_from) and changed_at <= p_at;
  end if;
  if p_until is not null and exists (select 1 from auth.users u where u.id = p_user) then
    insert into public.entitlements as e (user_id, premium_until, changed_at) values (p_user, p_until, p_at)
    on conflict (user_id) do update set premium_until = excluded.premium_until, changed_at = excluded.changed_at
      where e.changed_at <= excluded.changed_at;
  end if;
  return true;
end;
$$;

-- ---------- Error reports about words ----------
create table public.word_reports (
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  word_id bigint not null references public.words on delete cascade,
  reason text not null check (reason in ('meaning', 'sentence', 'pronunciation', 'other')),
  created_at timestamptz not null default now(),
  primary key (user_id, word_id)
);
create index on public.word_reports (word_id);
alter table public.word_reports enable row level security;
create policy "own reports insert" on public.word_reports for insert to authenticated
  with check (user_id = (select auth.uid()) and private.can_read_word(word_id));
create policy "own reports read" on public.word_reports for select to authenticated using (user_id = (select auth.uid()));

revoke all on public.word_reports from anon, authenticated;
grant insert (word_id, reason), select on public.word_reports to authenticated;
revoke all on private.billing_events from public, anon, authenticated;
revoke all on all functions in schema private from public, anon, authenticated;
grant execute on function private.has_premium(), private.can_read_word(bigint), private.random_nickname() to authenticated;
revoke all on function public.league_table(), public.my_days(), public.roll_nickname(), public.delete_account(), public.submit_reviews(jsonb),
  public.apply_billing_event(text, timestamptz, uuid, timestamptz, uuid[]) from public, anon, authenticated;
grant execute on function public.league_table(), public.my_days(), public.roll_nickname(), public.delete_account(), public.submit_reviews(jsonb) to authenticated;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    grant execute on function public.apply_billing_event(text, timestamptz, uuid, timestamptz, uuid[]) to service_role;
  end if;
end $$;
