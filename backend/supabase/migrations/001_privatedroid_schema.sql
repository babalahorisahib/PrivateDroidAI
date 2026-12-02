-- PrivateDroid AI — Supabase PostgreSQL Schema & RLS Policies
-- Ready for deployment when Supabase is connected.
-- Note: Continuous screen frames and notification payloads are NEVER stored here.

-- 1. User Profiles
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(trim(display_name)) between 1 and 60),
  created_at timestamptz not null default now()
);

-- 2. Paired Devices (Windows Desktop & Android Phones)
create table if not exists public.paired_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  device_name text not null check (char_length(trim(device_name)) between 1 and 60),
  device_identity text not null unique,
  platform text not null check (platform in ('windows', 'android')),
  public_key text not null,
  pairing_status text not null default 'trusted' check (pairing_status in ('pending', 'trusted', 'revoked')),
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  revoked_at timestamptz
);

create index if not exists idx_paired_devices_user_id
  on public.paired_devices (user_id, pairing_status);

-- 3. Single-Use QR Pairing Sessions
create table if not exists public.pairing_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  desktop_device_id uuid references public.paired_devices(id) on delete cascade,
  android_device_id uuid references public.paired_devices(id) on delete set null,
  token_hash text not null unique,
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_pairing_sessions_token_hash
  on public.pairing_sessions (token_hash);

-- 4. Connection History / Sessions
create table if not exists public.connection_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  desktop_device_id uuid references public.paired_devices(id) on delete cascade,
  android_device_id uuid references public.paired_devices(id) on delete cascade,
  connection_status text not null check (connection_status in ('connected', 'disconnected', 'revoked', 'expired')),
  started_at timestamptz not null default now(),
  ended_at timestamptz
);

create index if not exists idx_connection_sessions_user_id
  on public.connection_sessions (user_id, started_at desc);

-- 5. User Privacy & Sync Preferences (Strict Privacy Defaults: ALL OFF)
create table if not exists public.user_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  clipboard_enabled boolean not null default false,
  notifications_enabled boolean not null default false,
  cloud_backup_enabled boolean not null default false,
  privacy_settings jsonb not null default '{"hide_sensitive_previews": true, "require_confirm_on_connect": true}'::jsonb,
  updated_at timestamptz not null default now()
);

-- 6. Row-Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.paired_devices enable row level security;
alter table public.pairing_sessions enable row level security;
alter table public.connection_sessions enable row level security;
alter table public.user_preferences enable row level security;

-- Profiles policies
create policy "profiles_select_own" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);

create policy "profiles_insert_own" on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = id);

create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Paired devices policies
create policy "paired_devices_select_own" on public.paired_devices
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "paired_devices_insert_own" on public.paired_devices
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "paired_devices_update_own" on public.paired_devices
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "paired_devices_delete_own" on public.paired_devices
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- Pairing sessions policies
create policy "pairing_sessions_select_own" on public.pairing_sessions
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "pairing_sessions_insert_own" on public.pairing_sessions
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "pairing_sessions_update_own" on public.pairing_sessions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Connection sessions policies
create policy "connection_sessions_select_own" on public.connection_sessions
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "connection_sessions_insert_own" on public.connection_sessions
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "connection_sessions_update_own" on public.connection_sessions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- User preferences policies
create policy "user_preferences_select_own" on public.user_preferences
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "user_preferences_insert_own" on public.user_preferences
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "user_preferences_update_own" on public.user_preferences
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
