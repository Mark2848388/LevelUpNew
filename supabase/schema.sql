-- LevelUp Supabase schema

create table if not exists profiles (
  id uuid primary key references auth.users on delete cascade,
  username text unique not null,
  email text,
  avatar_url text,
  level int default 1,
  xp int default 0,
  xp_to_next int default 500,
  rank text default 'Бронза',
  streak_days int default 0,
  total_workouts int default 0,
  total_xp int default 0,
  is_online boolean default false,
  last_active timestamptz,
  country text,
  created_at timestamptz default now()
);

create table if not exists workouts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  type_id text,
  type_name text,
  icon text,
  duration_minutes int,
  calories int,
  distance_km float,
  difficulty text,
  xp_earned int,
  notes text,
  created_at timestamptz default now()
);

create table if not exists habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  title text not null,
  icon text,
  is_completed_today boolean default false,
  streak int default 0,
  completed_dates timestamptz[],
  created_at timestamptz default now()
);

create table if not exists challenges (
  id uuid primary key default gen_random_uuid(),
  title text,
  description text,
  challenger_id uuid references profiles(id),
  opponent_id uuid references profiles(id),
  challenger_xp int default 0,
  opponent_xp int default 0,
  reward_xp int default 1000,
  ends_at timestamptz,
  status text default 'active',
  created_at timestamptz default now()
);

create table if not exists friendships (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  friend_id uuid references profiles(id) on delete cascade,
  status text default 'pending', -- pending, accepted
  created_at timestamptz default now(),
  unique(user_id, friend_id)
);

-- RLS
alter table profiles enable row level security;
alter table workouts enable row level security;
alter table habits enable row level security;
alter table challenges enable row level security;
alter table friendships enable row level security;

create policy "Public profiles" on profiles for select using (true);
create policy "Users update own profile" on profiles for update using (auth.uid() = id);
create policy "Users insert own profile" on profiles for insert with check (auth.uid() = id);

create policy "Users see own workouts" on workouts for all using (auth.uid() = user_id);
create policy "Users see own habits" on habits for all using (auth.uid() = user_id);
create policy "Users see challenges" on challenges for select using (true);
create policy "Users manage friendships" on friendships for all using (auth.uid() = user_id or auth.uid() = friend_id);
