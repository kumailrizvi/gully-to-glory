-- Auction night: leaderboard setup
-- Paste this whole file into Supabase → SQL Editor → New query, then press Run.
-- Safe to run more than once.

-- 1. The table. Each device keeps one row: its best sale.
create table if not exists public.leaderboard (
  player_id  uuid primary key,
  name       text not null check (char_length(name) between 1 and 24),
  league     text not null check (league in ('psl-2026','psl-2025','ipl-2026','ilt20','sa20')),
  tier       text not null check (char_length(tier) <= 20),
  team       text not null check (char_length(team) <= 40),
  col        text check (col ~ '^#[0-9a-fA-F]{6}$'),
  num        text check (num ~ '^[0-9]{1,3}$'),
  usd        integer not null check (usd between 0 and 5000000),
  updated_at timestamptz not null default now()
);

-- 2. Lock the table: visitors can't read or write it directly.
alter table public.leaderboard enable row level security;
revoke all on public.leaderboard from anon, authenticated;

-- 3. A public, read-only view. It hides each player's secret id and shows a
--    one-way fingerprint instead, so the page can highlight "you".
--    (Supabase may label this a "security definer view" — that's intended:
--    it's the only way visitors can read the board.)
create or replace view public.leaderboard_public as
select
  encode(sha256(convert_to(player_id::text, 'UTF8')), 'hex') as pub,
  name, league, tier, team, col, num, usd, updated_at
from public.leaderboard;

grant select on public.leaderboard_public to anon, authenticated;

-- 4. The only way to post a score. It keeps each device's best sale and
--    ignores a lower one.
create or replace function public.submit_score(
  p_id uuid, p_name text, p_league text, p_tier text, p_team text,
  p_col text, p_num text, p_usd integer
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.leaderboard as lb
    (player_id, name, league, tier, team, col, num, usd, updated_at)
  values
    (p_id, left(trim(p_name), 24), p_league, left(p_tier, 20), left(p_team, 40),
     nullif(p_col, ''), nullif(p_num, ''), p_usd, now())
  on conflict (player_id) do update
    set name = excluded.name, league = excluded.league, tier = excluded.tier,
        team = excluded.team, col = excluded.col, num = excluded.num,
        usd = excluded.usd, updated_at = now()
    where excluded.usd > lb.usd;
end;
$$;

revoke all on function public.submit_score(uuid, text, text, text, text, text, text, integer) from public;
grant execute on function public.submit_score(uuid, text, text, text, text, text, text, integer) to anon, authenticated;

-- To wipe the board later:  truncate public.leaderboard;
