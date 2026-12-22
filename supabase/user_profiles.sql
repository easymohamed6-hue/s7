create table if not exists public.user_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  public_id text not null unique
    default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8))
    check (public_id ~ '^[A-F0-9]{8}$'),
  device_type text check (device_type is null or length(device_type) <= 100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.user_profiles enable row level security;
revoke all on table public.user_profiles from anon, authenticated;
grant select on table public.user_profiles to authenticated;

drop policy if exists "users can read their own profile" on public.user_profiles;
create policy "users can read their own profile"
  on public.user_profiles
  for select
  to authenticated
  using (user_id = (select auth.uid()));

create or replace function public.create_user_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_profiles (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists create_user_profile_after_signup on auth.users;
create trigger create_user_profile_after_signup
  after insert on auth.users
  for each row execute function public.create_user_profile();

insert into public.user_profiles (user_id)
select id from auth.users
on conflict (user_id) do nothing;

create or replace function public.record_my_device(p_device_type text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if p_device_type is null
      or length(btrim(p_device_type)) = 0
      or length(btrim(p_device_type)) > 100 then
    raise exception 'Invalid device type' using errcode = '22023';
  end if;

  update public.user_profiles
  set device_type = btrim(p_device_type),
      updated_at = now()
  where user_id = (select auth.uid());

  if not found then
    raise exception 'Profile not found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.record_my_device(text) from public, anon;
grant execute on function public.record_my_device(text) to authenticated;
