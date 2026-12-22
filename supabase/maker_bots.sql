create table if not exists public.maker_bots (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users (id) on delete cascade,
  application_id text not null unique
    check (application_id ~ '^[0-9]{17,20}$'),
  bot_name text not null check (length(bot_name) between 1 and 100),
  guild_id text not null check (guild_id ~ '^[0-9]{17,20}$'),
  voice_channel_id text check (
    voice_channel_id is null or voice_channel_id ~ '^[0-9]{17,20}$'
  ),
  modules text[] not null
    default array['voice_presence', 'help', 'ping']::text[]
    check (
      cardinality(modules) > 0
      and modules <@ array['voice_presence', 'help', 'ping']::text[]
    ),
  enabled boolean not null default true,
  status text not null default 'starting'
    check (status in ('starting', 'running', 'stopped', 'error')),
  status_message text check (
    status_message is null or length(status_message) <= 300
  ),
  encrypted_token text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_seen_at timestamptz
);

create index if not exists maker_bots_owner_id_idx
  on public.maker_bots (owner_id, created_at desc);
create index if not exists maker_bots_enabled_idx
  on public.maker_bots (enabled) where enabled;

alter table public.maker_bots enable row level security;
revoke all on table public.maker_bots from anon, authenticated;
grant all on table public.maker_bots to service_role;
