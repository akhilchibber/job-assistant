-- Run this ONCE in the Supabase Dashboard > SQL Editor.
-- It creates a one-row table and an RPC that the GitHub Actions
-- keep-alive workflow calls daily, generating real database activity
-- so the free-tier project is not paused for inactivity.

create table if not exists public.keepalive (
  id integer primary key,
  pinged_at timestamptz not null default now()
);

insert into public.keepalive (id) values (1)
on conflict (id) do nothing;

alter table public.keepalive enable row level security;

drop policy if exists "keepalive is readable" on public.keepalive;
create policy "keepalive is readable"
  on public.keepalive for select
  to anon, authenticated
  using (true);

create or replace function public.keepalive_ping()
returns timestamptz
language sql
security definer
set search_path = public
as $$
  insert into public.keepalive (id, pinged_at)
  values (1, now())
  on conflict (id) do update set pinged_at = excluded.pinged_at
  returning pinged_at;
$$;

revoke all on function public.keepalive_ping() from public;
grant execute on function public.keepalive_ping() to anon, authenticated;
