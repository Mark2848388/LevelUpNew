-- LevelUp v1.2+: sports, calories, challenges

-- Workouts: sport type + calories
alter table public.workouts
  add column if not exists sport_type text not null default 'strength',
  add column if not exists calories_burned integer not null default 0 check (calories_burned >= 0);

-- Challenges (1v1 friend duels)
create table if not exists public.challenges (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references public.profiles(id) on delete cascade,
  opponent_id uuid not null references public.profiles(id) on delete cascade,
  type text not null check (type in ('xpRace','workoutCount','streak','calories')),
  status text not null default 'pending'
    check (status in ('pending','active','completed','declined','expired')),
  target_value integer not null default 100 check (target_value > 0),
  creator_progress integer not null default 0,
  opponent_progress integer not null default 0,
  starts_at timestamptz not null default now(),
  ends_at timestamptz not null,
  created_at timestamptz not null default now(),
  winner_id uuid references public.profiles(id),
  title text,
  check (creator_id <> opponent_id)
);

create index if not exists challenges_users_idx
  on public.challenges(creator_id, opponent_id, status);

-- RLS
alter table public.challenges enable row level security;

drop policy if exists challenges_select on public.challenges;
create policy challenges_select on public.challenges
  for select using (
    auth.uid() = creator_id or auth.uid() = opponent_id
  );

drop policy if exists challenges_insert on public.challenges;
create policy challenges_insert on public.challenges
  for insert with check (auth.uid() = creator_id);

drop policy if exists challenges_update on public.challenges;
create policy challenges_update on public.challenges
  for update using (
    auth.uid() = creator_id or auth.uid() = opponent_id
  );

-- Expire old challenges (optional helper)
create or replace function public.expire_old_challenges()
returns void
language plpgsql
security definer
as $$
begin
  update public.challenges
  set status = 'expired'
  where status = 'active'
    and ends_at < now();
end;
$$;
