create table if not exists public.app_control (
  id smallint primary key default 1 check (id = 1),
  status text not null default 'open' check (status in ('open', 'close'))
);

insert into public.app_control (id, status)
values (1, 'open')
on conflict (id) do nothing;

alter table public.app_control enable row level security;

grant usage on schema public to anon;
revoke all on table public.app_control from anon, authenticated;
grant select on table public.app_control to anon;

drop policy if exists "public can read app status" on public.app_control;
create policy "public can read app status"
  on public.app_control
  for select
  to anon
  using (id = 1);
