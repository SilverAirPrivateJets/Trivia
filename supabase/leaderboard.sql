-- Silver Air Trivia leaderboard
-- Paste into Supabase > SQL Editor > New query > Run. Safe to run more than once.
-- Uses its own table (trivia_scores) and two functions (trivia_submit, trivia_top).
-- Nothing here touches the Cleaning Desk tables.

create table if not exists public.trivia_scores (
  id bigserial primary key,
  name text not null,
  score int not null,
  correct int not null,
  total int not null,
  best_streak int not null default 0,
  created_at timestamptz not null default now()
);
alter table public.trivia_scores enable row level security;
revoke all on public.trivia_scores from anon, authenticated;
create index if not exists trivia_scores_score_idx on public.trivia_scores (score desc, created_at);

-- Save one finished game. Checks the numbers are possible for the game's scoring.
create or replace function public.trivia_submit(p_name text, p_score int, p_correct int, p_total int, p_streak int)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  n text := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
begin
  if length(n) < 1 or length(n) > 40 then raise exception 'bad_name'; end if;
  if p_total is null or p_total < 1 or p_total > 60 then raise exception 'bad_score'; end if;
  if p_correct is null or p_correct < 0 or p_correct > p_total then raise exception 'bad_score'; end if;
  if p_streak is null or p_streak < 0 or p_streak > p_correct then raise exception 'bad_score'; end if;
  if p_score is null or p_score < 0 or p_score > p_correct * 175 then raise exception 'bad_score'; end if;
  -- simple flood guard: at most 20 saves a minute across everyone
  if (select count(*) from public.trivia_scores where created_at > now() - interval '1 minute') >= 20 then
    raise exception 'slow_down';
  end if;
  insert into public.trivia_scores (name, score, correct, total, best_streak)
  values (n, p_score, p_correct, p_total, p_streak);
end;
$$;

-- Top players: each name's best game, highest score first (earlier time wins a tie).
create or replace function public.trivia_top(p_limit int default 10)
returns table (name text, score int, correct int, total int, created_at timestamptz)
language sql
security definer
set search_path = public
stable
as $$
  select b.name, b.score, b.correct, b.total, b.created_at
  from (
    select distinct on (lower(s.name)) s.name, s.score, s.correct, s.total, s.created_at
    from public.trivia_scores s
    order by lower(s.name), s.score desc, s.created_at asc
  ) b
  order by b.score desc, b.created_at asc
  limit least(greatest(coalesce(p_limit, 10), 1), 50);
$$;

revoke all on function public.trivia_submit(text, int, int, int, int) from public;
revoke all on function public.trivia_top(int) from public;
grant execute on function public.trivia_submit(text, int, int, int, int) to anon, authenticated;
grant execute on function public.trivia_top(int) to anon, authenticated;
