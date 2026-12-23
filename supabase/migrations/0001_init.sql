-- Dil Sınavı Hazırlık: core schema. Rule: clients read what RLS allows and never write XP, leagues or entitlements.
create schema if not exists private;
revoke all on schema private from public;

create table public.decks (
  id text primary key,
  title text not null,
  is_premium boolean not null default false
);

create table public.words (
  id bigint generated always as identity primary key,
  lemma text not null,
  pos text not null,
  ipa text,
  meaning_tr text not null,
  example_en text not null,
  example_tr text not null,
  synonyms text[] not null default '{}',
  antonyms text[] not null default '{}',
  source text not null,
  status text not null default 'draft' check (status in ('draft', 'reviewed', 'published')),
  updated_at timestamptz not null default now(),
  unique (lemma, pos)
);

create table public.deck_words (
  deck_id text not null references public.decks on delete cascade,
  word_id bigint not null references public.words on delete cascade,
  rank integer not null,
  primary key (deck_id, word_id)
);
create index on public.deck_words (word_id);

create table public.profiles (
  user_id uuid primary key references auth.users on delete cascade,
  nickname text not null check (nickname ~ '^[[:alnum:]_ ]{2,20}$'),
  deck_id text references public.decks,
  exam_date date,
  daily_goal smallint not null default 30 check (daily_goal between 5 and 100),
  created_at timestamptz not null default now()
);

create table public.entitlements (
  user_id uuid primary key references auth.users on delete cascade,
  premium_until timestamptz not null
);

create table public.card_states (
  user_id uuid not null references auth.users on delete cascade,
  word_id bigint not null references public.words on delete cascade,
  due timestamptz not null,
  stability real not null,
  difficulty real not null,
  state smallint not null check (state between 0 and 3),
  reps integer not null default 0,
  lapses integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (user_id, word_id)
);
create index on public.card_states (user_id, due);

create table public.favorites (
  user_id uuid not null references auth.users on delete cascade,
  word_id bigint not null references public.words on delete cascade,
  primary key (user_id, word_id)
);

create table public.review_events (
  id uuid primary key,
  user_id uuid not null references auth.users on delete cascade,
  word_id bigint not null references public.words on delete cascade,
  rating smallint not null check (rating between 1 and 4),
  kind text not null check (kind in ('swipe', 'check')),
  reviewed_at timestamptz not null,
  received_at timestamptz not null default now(),
  xp smallint not null
);
create index on public.review_events (user_id, received_at);
create index on public.review_events (user_id, word_id, received_at);

create table public.weekly_xp (
  user_id uuid not null references auth.users on delete cascade,
  week_start date not null,
  cohort integer not null default 0,
  xp integer not null default 0,
  primary key (user_id, week_start)
);
create index on public.weekly_xp (week_start, cohort, xp desc);

create function private.has_premium() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.entitlements e
                 where e.user_id = (select auth.uid()) and e.premium_until > now());
$$;

create function private.can_read_word(p_word bigint) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.words w
    join public.deck_words dw on dw.word_id = w.id
    join public.decks d on d.id = dw.deck_id
    where w.id = p_word and w.status = 'published'
      and (not d.is_premium or private.has_premium()));
$$;

alter table public.decks enable row level security;
alter table public.words enable row level security;
alter table public.deck_words enable row level security;
alter table public.profiles enable row level security;
alter table public.entitlements enable row level security;
alter table public.card_states enable row level security;
alter table public.favorites enable row level security;
alter table public.review_events enable row level security;
alter table public.weekly_xp enable row level security;

create policy "read decks" on public.decks for select to authenticated using (true);
create policy "read deck words" on public.deck_words for select to authenticated using (private.can_read_word(word_id));
create policy "read allowed words" on public.words for select to authenticated using (private.can_read_word(id));
create policy "own profile read" on public.profiles for select to authenticated using (user_id = (select auth.uid()));
create policy "own profile insert" on public.profiles for insert to authenticated with check (user_id = (select auth.uid()));
create policy "own profile update" on public.profiles for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "own entitlement read" on public.entitlements for select to authenticated using (user_id = (select auth.uid()));
create policy "own cards" on public.card_states for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and private.can_read_word(word_id));
create policy "own favorites" on public.favorites for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()) and private.can_read_word(word_id));
create policy "own events read" on public.review_events for select to authenticated using (user_id = (select auth.uid()));
create policy "own xp read" on public.weekly_xp for select to authenticated using (user_id = (select auth.uid()));

-- The only way to earn XP. Idempotent per event id; XP is computed here, never sent by the client.
create function public.submit_reviews(events jsonb) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  daily_cap constant integer := 1000;
  uid uuid := (select auth.uid());
  day_start timestamptz := date_trunc('day', now() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
  week date := date_trunc('week', now() at time zone 'Europe/Istanbul')::date;
  ev record;
  combo integer := 0;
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

    if exists (select 1 from public.review_events r
               where r.user_id = uid and r.word_id = ev.word_id and r.received_at >= day_start) then
      gain := 0;
    elsif ev.rating >= 3 then
      combo := combo + 1;
      gain := 10 * case when combo >= 10 then 5 when combo >= 5 then 3 when combo >= 3 then 2 else 1 end;
    else
      combo := 0;
      gain := 2;
    end if;
    gain := least(gain, greatest(0, daily_cap - today - gained));

    insert into public.review_events (id, user_id, word_id, rating, kind, reviewed_at, xp)
    values (ev.id, uid, ev.word_id, ev.rating, ev.kind, ev.reviewed_at, gain);
    gained := gained + gain;
  end loop;

  if gained > 0 then
    insert into public.weekly_xp as w (user_id, week_start, xp) values (uid, week, gained)
    on conflict (user_id, week_start) do update set xp = w.xp + excluded.xp;
  end if;
  return gained;
end;
$$;

-- Leaderboard exposes nickname and XP only; never user ids.
create function public.league_table() returns table (place bigint, nickname text, xp integer, is_me boolean)
language sql stable security definer set search_path = '' as $$
  with me as (
    select w.week_start, w.cohort from public.weekly_xp w
    where w.user_id = (select auth.uid())
      and w.week_start = date_trunc('week', now() at time zone 'Europe/Istanbul')::date)
  select rank() over (order by w.xp desc), p.nickname, w.xp, w.user_id = (select auth.uid())
  from public.weekly_xp w
  join me on me.week_start = w.week_start and me.cohort = w.cohort
  join public.profiles p on p.user_id = w.user_id
  order by w.xp desc limit 30;
$$;

revoke all on all tables in schema public from anon, authenticated;
grant select on public.decks, public.words, public.deck_words, public.entitlements, public.review_events, public.weekly_xp to authenticated;
grant select, insert on public.profiles to authenticated;
grant update (nickname, deck_id, exam_date, daily_goal) on public.profiles to authenticated;
grant select, insert, update on public.card_states to authenticated;
grant select, insert, delete on public.favorites to authenticated;

revoke all on all functions in schema public, private from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.has_premium(), private.can_read_word(bigint) to authenticated;
grant execute on function public.submit_reviews(jsonb), public.league_table() to authenticated;
