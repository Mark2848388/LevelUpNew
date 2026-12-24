-- LevelUp core schema. Apply once to the dedicated LevelUp Supabase project.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Player',
  friend_code text not null unique,
  photo_url text,
  level integer not null default 1 check (level >= 1),
  xp integer not null default 0 check (xp >= 0),
  total_xp bigint not null default 0 check (total_xp >= 0),
  rank text not null default 'bronze',
  current_streak integer not null default 0,
  best_streak integer not null default 0,
  stats jsonb not null default '{"strength":0,"endurance":0,"discipline":0,"consistency":0,"focus":0}'::jsonb,
  created_at timestamptz not null default now(),
  last_active_at timestamptz
);

create table if not exists public.workouts (
  id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  performed_at timestamptz not null default now(),
  duration_minutes integer not null default 0 check (duration_minutes between 0 and 360),
  xp_earned integer not null default 0 check (xp_earned >= 0),
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists workouts_user_date_idx on public.workouts(user_id, performed_at desc);

create table if not exists public.workout_exercises (
  id uuid primary key default gen_random_uuid(),
  workout_id uuid not null references public.workouts(id) on delete cascade,
  name text not null,
  muscle_group text not null default 'full',
  notes text
);
create table if not exists public.workout_sets (
  id uuid primary key default gen_random_uuid(),
  exercise_id uuid not null references public.workout_exercises(id) on delete cascade,
  set_number integer not null check (set_number between 1 and 30),
  weight numeric(8,2) not null default 0 check (weight between 0 and 500),
  reps integer not null check (reps between 1 and 100),
  rpe integer check (rpe between 1 and 10),
  unique(exercise_id, set_number)
);

create table if not exists public.xp_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount integer not null check (amount > 0),
  reason text not null,
  reference_id uuid,
  created_at timestamptz not null default now()
);
create index if not exists xp_history_user_date_idx on public.xp_history(user_id, created_at desc);
create unique index if not exists xp_history_unique_reference_idx on public.xp_history(user_id,reason,reference_id) where reference_id is not null;

create table if not exists public.friendships (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  friend_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted')),
  created_at timestamptz not null default now(),
  unique(user_id, friend_id),
  check(user_id <> friend_id)
);

create table if not exists public.habits (
  id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  description text,
  icon text not null default '✅',
  xp_reward integer not null default 15 check (xp_reward between 1 and 100),
  frequency text not null default 'daily',
  week_days integer[] not null default array[1,2,3,4,5,6,7],
  target_count integer not null default 1,
  current_streak integer not null default 0,
  best_streak integer not null default 0,
  completed_dates timestamptz[] not null default '{}',
  created_at timestamptz not null default now(),
  is_active boolean not null default true
);
create table if not exists public.habit_completions (
  id uuid primary key default gen_random_uuid(),
  habit_id uuid not null references public.habits(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  completed_at timestamptz not null default now(),
  xp_earned integer not null default 15 check (xp_earned between 1 and 100)
);

create unique index if not exists habit_one_completion_per_day_idx on public.habit_completions(habit_id, ((completed_at at time zone 'UTC')::date));

create table if not exists public.achievements (
  code text primary key,
  title text not null,
  description text not null,
  icon text not null,
  xp_reward integer not null default 0,
  sort_order integer not null default 0
);
create table if not exists public.user_achievements (
  user_id uuid not null references public.profiles(id) on delete cascade,
  achievement_code text not null references public.achievements(code) on delete cascade,
  unlocked_at timestamptz not null default now(),
  primary key(user_id, achievement_code)
);

insert into public.achievements(code,title,description,icon,xp_reward,sort_order) values
 ('first_workout','Первый шаг','Запиши свою первую тренировку','🏁',25,1),
 ('ten_workouts','Стабильность','Заверши 10 тренировок','💪',100,2),
 ('fifty_workouts','Железная воля','Заверши 50 тренировок','🏆',300,3),
 ('xp_500','Первые 500 XP','Набери 500 опыта','✨',50,4),
 ('xp_5000','Легенда опыта','Набери 5000 опыта','🌟',250,5)
on conflict(code) do nothing;

create or replace function public.handle_new_levelup_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare v_code text;
begin
  v_code := upper(substr(md5(new.id::text || clock_timestamp()::text || random()::text),1,8));
  insert into public.profiles(id,display_name,friend_code)
  values(new.id,coalesce(new.raw_user_meta_data->>'display_name','Player'),v_code)
  on conflict(id) do nothing;
  return new;
end;
$$;
revoke all on function public.handle_new_levelup_user() from public, anon, authenticated;
drop trigger if exists on_levelup_auth_user_created on auth.users;
create trigger on_levelup_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_levelup_user();

create or replace function public.award_xp(p_user_id uuid,p_amount integer,p_reason text,p_reference_id uuid default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_level integer;
  v_xp integer;
  v_total bigint;
  v_need integer;
  v_rank text;
  v_amount integer;
  v_duration integer;
  v_sets integer;
  v_volume numeric;
begin
  if auth.uid() is null or auth.uid() <> p_user_id then raise exception 'not_allowed'; end if;
  if p_reference_id is null then raise exception 'reference_required'; end if;

  -- Never trust XP sent by the client: derive it from saved workout/set rows or a
  -- validated habit-completion row inside the database transaction.
  if p_reason = 'workout' then
    select duration_minutes into v_duration
    from public.workouts
    where id=p_reference_id and user_id=p_user_id
    for update;
    if not found then raise exception 'workout_not_found'; end if;

    select count(*),coalesce(sum(s.weight*s.reps),0)
      into v_sets,v_volume
    from public.workout_exercises e
    join public.workout_sets s on s.exercise_id=e.id
    where e.workout_id=p_reference_id;
    if v_sets > 100 then raise exception 'too_many_sets'; end if;
    v_amount := v_duration*2 + v_sets*5 + round(v_volume/100)::integer;
    update public.workouts set xp_earned=v_amount where id=p_reference_id;
  elsif p_reason = 'habit' then
    select h.xp_reward into v_amount
    from public.habit_completions hc
    join public.habits h on h.id=hc.habit_id and h.user_id=hc.user_id
    where hc.id=p_reference_id and hc.user_id=p_user_id;
    if not found then raise exception 'habit_completion_not_found'; end if;
  else
    raise exception 'unsupported_xp_reason';
  end if;

  if v_amount <= 0 or v_amount > 10000 then raise exception 'invalid_xp_amount'; end if;
  select level,xp,total_xp into v_level,v_xp,v_total
  from public.profiles where id=p_user_id for update;
  if not found then raise exception 'profile_not_found'; end if;

  v_xp := v_xp + v_amount;
  loop
    v_need := round(100 * v_level * 1.4);
    exit when v_xp < v_need;
    v_xp := v_xp - v_need;
    v_level := v_level + 1;
  end loop;
  v_rank := case when v_level >= 80 then 'grandmaster' when v_level >= 60 then 'master'
    when v_level >= 45 then 'diamond' when v_level >= 30 then 'platinum'
    when v_level >= 18 then 'gold' when v_level >= 8 then 'silver' else 'bronze' end;
  update public.profiles
    set level=v_level,xp=v_xp,total_xp=v_total+v_amount,rank=v_rank,last_active_at=now()
    where id=p_user_id;
  insert into public.xp_history(user_id,amount,reason,reference_id)
    values(p_user_id,v_amount,p_reason,p_reference_id);
end;
$$;
revoke all on function public.award_xp(uuid,integer,text,uuid) from public, anon;
grant execute on function public.award_xp(uuid,integer,text,uuid) to authenticated;

-- Friend-visible XP rows power a privacy-limited weekly leaderboard.
create or replace view public.weekly_leaderboard with (security_invoker=true) as
select p.id as user_id,p.display_name,p.friend_code,p.level,p.rank,
       coalesce(sum(x.amount),0)::bigint as weekly_xp
from public.profiles p
left join public.xp_history x on x.user_id=p.id
  and x.created_at >= date_trunc('week',now())
group by p.id,p.display_name,p.friend_code,p.level,p.rank;

alter table public.profiles enable row level security;
alter table public.workouts enable row level security;
alter table public.workout_exercises enable row level security;
alter table public.workout_sets enable row level security;
alter table public.xp_history enable row level security;
alter table public.friendships enable row level security;
alter table public.habits enable row level security;
alter table public.habit_completions enable row level security;
alter table public.achievements enable row level security;
alter table public.user_achievements enable row level security;

create policy "Profiles are visible to signed-in users" on public.profiles for select to authenticated using (true);
create policy "Users update own profile" on public.profiles for update to authenticated using ((select auth.uid())=id) with check ((select auth.uid())=id);

create policy "Own workouts" on public.workouts for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy "Own exercises" on public.workout_exercises for all to authenticated
using (exists(select 1 from public.workouts w where w.id=workout_id and w.user_id=(select auth.uid())))
with check (exists(select 1 from public.workouts w where w.id=workout_id and w.user_id=(select auth.uid())));
create policy "Own sets" on public.workout_sets for all to authenticated
using (exists(select 1 from public.workout_exercises e join public.workouts w on w.id=e.workout_id where e.id=exercise_id and w.user_id=(select auth.uid())))
with check (exists(select 1 from public.workout_exercises e join public.workouts w on w.id=e.workout_id where e.id=exercise_id and w.user_id=(select auth.uid())));

create policy "XP history visible to owner and accepted friends" on public.xp_history for select to authenticated
using (user_id=(select auth.uid()) or exists(
  select 1 from public.friendships f where f.status='accepted'
  and ((f.user_id=(select auth.uid()) and f.friend_id=user_id) or (f.friend_id=(select auth.uid()) and f.user_id=user_id))
));
create policy "Users send pending friend requests" on public.friendships for insert to authenticated
with check (user_id=(select auth.uid()) and status='pending');
create policy "Users can see their friendships" on public.friendships for select to authenticated
using (user_id=(select auth.uid()) or friend_id=(select auth.uid()));
create policy "Recipients can accept requests" on public.friendships for update to authenticated
using (friend_id=(select auth.uid())) with check (friend_id=(select auth.uid()) and status='accepted');

create policy "Own habits" on public.habits for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy "Own habit completions" on public.habit_completions for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy "Achievements are readable" on public.achievements for select to authenticated using (true);
create policy "Own unlocked achievements" on public.user_achievements for select to authenticated using ((select auth.uid())=user_id);


grant select on public.profiles,public.achievements,public.weekly_leaderboard to authenticated;
grant update(display_name,photo_url,stats,current_streak,best_streak,last_active_at) on public.profiles to authenticated;
grant select,insert,update,delete on public.workouts,public.workout_exercises,public.workout_sets,public.friendships,public.habits,public.habit_completions to authenticated;
grant select on public.xp_history to authenticated;
grant select on public.user_achievements to authenticated;

-- Realtime for profile/workout/habit streams used by Flutter.
alter publication supabase_realtime add table public.profiles;
alter publication supabase_realtime add table public.workouts;
alter publication supabase_realtime add table public.habits;


-- Only award achievements after checking actual server-side progress.
create or replace function public.check_and_unlock_achievements(p_user_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare v_workouts bigint; v_xp bigint;
begin
  if auth.uid() is null or auth.uid() <> p_user_id then raise exception 'not_allowed'; end if;
  select count(*) into v_workouts from public.workouts where user_id=p_user_id;
  select total_xp into v_xp from public.profiles where id=p_user_id;
  insert into public.user_achievements(user_id,achievement_code)
  select p_user_id,a.code from public.achievements a
  where (a.code='first_workout' and v_workouts>=1)
     or (a.code='ten_workouts' and v_workouts>=10)
     or (a.code='fifty_workouts' and v_workouts>=50)
     or (a.code='xp_500' and v_xp>=500)
     or (a.code='xp_5000' and v_xp>=5000)
  on conflict(user_id,achievement_code) do nothing;
end; $$;
revoke all on function public.check_and_unlock_achievements(uuid) from public, anon;
grant execute on function public.check_and_unlock_achievements(uuid) to authenticated;

create or replace function public.guard_friendship_update()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.user_id is distinct from old.user_id or new.friend_id is distinct from old.friend_id
     or old.status <> 'pending' or new.status <> 'accepted' then
    raise exception 'Only the recipient can accept a pending friend request';
  end if;
  return new;
end; $$;
drop trigger if exists guard_friendship_update_trigger on public.friendships;
create trigger guard_friendship_update_trigger before update on public.friendships
for each row execute function public.guard_friendship_update();
revoke all on function public.guard_friendship_update() from public, anon, authenticated;
