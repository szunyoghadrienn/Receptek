-- Mit főzzek? – egyszeri adatbázis-beállítás (Supabase SQL Editor)

create table if not exists public.family_members (email text primary key);

create or replace function public.is_family() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.family_members
                 where lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')));
$$;
grant execute on function public.is_family() to authenticated;

create table if not exists public.recipes (
  id text primary key,
  data jsonb not null,
  created_by uuid default auth.uid(),
  updated_at timestamptz default now()
);

create table if not exists public.plans (
  user_id uuid not null default auth.uid(),
  week text not null,
  data jsonb not null,
  primary key (user_id, week)
);

alter table public.family_members enable row level security;
alter table public.recipes enable row level security;
alter table public.plans enable row level security;

create policy "csalad latja a tagokat" on public.family_members
  for select to authenticated using (public.is_family());
create policy "csalad kezeli a recepteket" on public.recipes
  for all to authenticated using (public.is_family()) with check (public.is_family());
create policy "mindenki a sajat menujet" on public.plans
  for all to authenticated
  using (user_id = auth.uid() and public.is_family())
  with check (user_id = auth.uid() and public.is_family());

grant select on public.family_members to authenticated;
grant select, insert, update, delete on public.recipes, public.plans to authenticated;

alter publication supabase_realtime add table public.recipes;

insert into storage.buckets (id, name, public) values ('photos', 'photos', true)
  on conflict (id) do nothing;
create policy "csalad feltolthet fotot" on storage.objects
  for insert to authenticated with check (bucket_id = 'photos' and public.is_family());
create policy "csalad torolhet fotot" on storage.objects
  for delete to authenticated using (bucket_id = 'photos' and public.is_family());

-- Családtagok (ide írd be anyukád és Attila e-mail címét is):
insert into public.family_members (email) values
  ('szunyoghadrienn@gmail.com')
on conflict do nothing;
