-- Gully to Glory: leaderboard update v2
-- Adds the hall of shame, spam protection, the top-50 limit and the new leagues.
-- Paste this whole file into Supabase → SQL Editor → New query, then press Run.
-- Run it once, after supabase-setup.sql. Safe to run again.

-- 1. New columns
alter table public.leaderboard
  add column if not exists worst_usd    integer,
  add column if not exists worst_league text,
  add column if not exists worst_team   text,
  add column if not exists unsold       integer not null default 0,
  add column if not exists plays        integer not null default 0,
  add column if not exists created_at   timestamptz not null default now(),
  add column if not exists ip_hash      text;

alter table public.leaderboard drop constraint if exists leaderboard_league_check;
alter table public.leaderboard add constraint leaderboard_league_check
  check (league in ('psl-2026','psl-2025','ipl-2026','ilt20','sa20','hundred','bbl','bpl','wpl-2026','hundred-w'));
alter table public.leaderboard drop constraint if exists leaderboard_worst_usd_check;
alter table public.leaderboard add constraint leaderboard_worst_usd_check
  check (worst_usd is null or worst_usd between 0 and 5000000);

create index if not exists leaderboard_created_idx on public.leaderboard (created_at);
create index if not exists leaderboard_ip_idx      on public.leaderboard (ip_hash, created_at);

-- Rows from before this update: count their best sale as one play
update public.leaderboard
   set plays = greatest(plays, 1), worst_usd = usd, worst_league = league, worst_team = team
 where usd > 0 and worst_usd is null;

-- 2. Public views (read-only). The main board now shows the top 50 only.
create or replace view public.leaderboard_public as
select encode(sha256(convert_to(player_id::text, 'UTF8')), 'hex') as pub,
       name, league, tier, team, col, num, usd, updated_at
  from public.leaderboard
 where usd > 0
 order by usd desc
 limit 50;

create or replace view public.shame_public as
select encode(sha256(convert_to(player_id::text, 'UTF8')), 'hex') as pub,
       name, unsold, plays, worst_usd, worst_league, worst_team
  from public.leaderboard
 where unsold > 0 or worst_usd is not null;

grant select on public.leaderboard_public, public.shame_public to anon, authenticated;

-- 3. Post every result (sold or unsold).
--    Keeps each device's best and cheapest sale and counts unsold auctions.
--    Spam limits: at most 5 new players per network per hour, 40 new players
--    across the whole game per 10 minutes, and one result per device every 2 seconds.
create or replace function public.submit_result(
  p_id uuid, p_name text, p_league text, p_tier text, p_team text,
  p_col text, p_num text, p_usd integer, p_sold boolean
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ip     text := '';
  v_recent integer;
  v_name   text := left(trim(coalesce(p_name, '')), 24);
  v_tier   text := case when p_sold then left(p_tier, 20) else 'Unsold' end;
  v_team   text := case when p_sold then left(p_team, 40) else '-' end;
  v_usd    integer := case when p_sold then p_usd else 0 end;
begin
  if p_league not in ('psl-2026','psl-2025','ipl-2026','ilt20','sa20','hundred','bbl','bpl','wpl-2026','hundred-w') then
    raise exception 'bad league';
  end if;
  if v_usd is null or v_usd < 0 or v_usd > 5000000 then raise exception 'bad amount'; end if;
  if v_name = '' then v_name := 'Player'; end if;

  if not exists (select 1 from leaderboard where player_id = p_id) then
    select count(*) into v_recent from leaderboard where created_at > now() - interval '10 minutes';
    if v_recent >= 40 then raise exception 'busy'; end if;

    begin
      v_ip := split_part(coalesce(current_setting('request.headers', true)::json ->> 'x-forwarded-for', ''), ',', 1);
    exception when others then
      v_ip := '';
    end;
    if v_ip <> '' then
      select count(*) into v_recent from leaderboard
       where ip_hash = md5(v_ip) and created_at > now() - interval '1 hour';
      if v_recent >= 5 then raise exception 'rate_limited'; end if;
    end if;

    insert into leaderboard (player_id, name, league, tier, team, col, num, usd,
                             worst_usd, worst_league, worst_team, unsold, plays,
                             created_at, updated_at, ip_hash)
    values (p_id, v_name, p_league, v_tier, v_team,
            case when p_sold then nullif(p_col, '') end, nullif(p_num, ''), v_usd,
            case when p_sold then v_usd end, case when p_sold then p_league end,
            case when p_sold then v_team end,
            case when p_sold then 0 else 1 end, 1,
            now(), now(), case when v_ip <> '' then md5(v_ip) end);
    return;
  end if;

  update leaderboard set
    plays        = plays + 1,
    unsold       = unsold + case when p_sold then 0 else 1 end,
    name         = v_name,
    num          = nullif(p_num, ''),
    league       = case when p_sold and v_usd > usd then p_league else league end,
    tier         = case when p_sold and v_usd > usd then v_tier else tier end,
    team         = case when p_sold and v_usd > usd then v_team else team end,
    col          = case when p_sold and v_usd > usd then nullif(p_col, '') else col end,
    usd          = case when p_sold and v_usd > usd then v_usd else usd end,
    worst_league = case when p_sold and (worst_usd is null or v_usd < worst_usd) then p_league else worst_league end,
    worst_team   = case when p_sold and (worst_usd is null or v_usd < worst_usd) then v_team else worst_team end,
    worst_usd    = case when p_sold and (worst_usd is null or v_usd < worst_usd) then v_usd else worst_usd end,
    updated_at   = now()
  where player_id = p_id
    and updated_at < now() - interval '2 seconds';
end;
$$;

revoke all on function public.submit_result(uuid, text, text, text, text, text, text, integer, boolean) from public;
grant execute on function public.submit_result(uuid, text, text, text, text, text, text, integer, boolean) to anon, authenticated;

-- To wipe everything later:  truncate public.leaderboard;
