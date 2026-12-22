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

create table if not exists public.tool_control (
  tool_key text primary key check (tool_key ~ '^[a-z0-9_]+$'),
  status text not null default 'open' check (status in ('open', 'close'))
);

insert into public.tool_control (tool_key, status)
values
  ('bot_servers', 'open'),
  ('maker_bots', 'open')
on conflict (tool_key) do nothing;

alter table public.tool_control enable row level security;

revoke all on table public.tool_control from anon, authenticated;
grant select on table public.tool_control to anon;

drop policy if exists "public can read tool status" on public.tool_control;
create policy "public can read tool status"
  on public.tool_control
  for select
  to anon
  using (true);
