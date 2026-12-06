-- ============================================================
-- Rezeptbuch – Einrichtung der Online-Datenbank (Supabase)
-- Einmal komplett im SQL Editor ausführen ("Run").
-- ============================================================

-- 1) Rezepte (jede Nutzerin sieht und ändert nur ihre eigenen)
create table if not exists public.recipes (
  id          text    not null,
  owner       uuid    not null default auth.uid() references auth.users on delete cascade,
  data        jsonb   not null,
  updated_at  bigint  not null,
  deleted     boolean not null default false,
  primary key (owner, id)
);
alter table public.recipes enable row level security;

drop policy if exists "recipes_select_own" on public.recipes;
drop policy if exists "recipes_insert_own" on public.recipes;
drop policy if exists "recipes_update_own" on public.recipes;
drop policy if exists "recipes_delete_own" on public.recipes;
create policy "recipes_select_own" on public.recipes for select to authenticated using (owner = auth.uid());
create policy "recipes_insert_own" on public.recipes for insert to authenticated with check (owner = auth.uid());
create policy "recipes_update_own" on public.recipes for update to authenticated using (owner = auth.uid()) with check (owner = auth.uid());
create policy "recipes_delete_own" on public.recipes for delete to authenticated using (owner = auth.uid());

-- 2) Freigabe-Links (pro Nutzerin ein geheimer Link)
create table if not exists public.shares (
  owner       uuid primary key default auth.uid() references auth.users on delete cascade,
  token       text not null unique,
  name        text,
  created_at  timestamptz not null default now()
);
alter table public.shares enable row level security;

drop policy if exists "shares_select_own" on public.shares;
drop policy if exists "shares_insert_own" on public.shares;
drop policy if exists "shares_update_own" on public.shares;
drop policy if exists "shares_delete_own" on public.shares;
create policy "shares_select_own" on public.shares for select to authenticated using (owner = auth.uid());
create policy "shares_insert_own" on public.shares for insert to authenticated with check (owner = auth.uid());
create policy "shares_update_own" on public.shares for update to authenticated using (owner = auth.uid()) with check (owner = auth.uid());
create policy "shares_delete_own" on public.shares for delete to authenticated using (owner = auth.uid());

-- 3) Lesezugriff für Freundinnen: nur mit gültigem Link, nur nicht-private Rezepte
create or replace function public.shared_book(p_token text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'name', s.name,
    'recipes', coalesce((
      select jsonb_agg(r.data order by r.updated_at desc)
      from public.recipes r
      where r.owner = s.owner
        and not r.deleted
        and coalesce((r.data->>'private')::boolean, false) = false
    ), '[]'::jsonb)
  )
  from public.shares s
  where s.token = p_token and length(p_token) >= 20;
$$;
revoke all on function public.shared_book(text) from public;
grant execute on function public.shared_book(text) to anon, authenticated;

-- 4) Fotos (öffentlich lesbar über schwer erratbare Adressen, schreiben nur in den eigenen Ordner)
insert into storage.buckets (id, name, public)
values ('photos', 'photos', true)
on conflict (id) do update set public = true;

drop policy if exists "photos_select_own" on storage.objects;
drop policy if exists "photos_insert_own" on storage.objects;
drop policy if exists "photos_update_own" on storage.objects;
drop policy if exists "photos_delete_own" on storage.objects;
create policy "photos_select_own" on storage.objects for select to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "photos_insert_own" on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "photos_update_own" on storage.objects for update to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "photos_delete_own" on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- 5) Rechte für angemeldete Nutzerinnen (neue Supabase-Projekte vergeben diese nicht automatisch)
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.recipes to authenticated;
grant select, insert, update, delete on public.shares  to authenticated;

-- ===== Update 1.3 (einzelne Rezepte teilen) =====
create index if not exists recipes_share_token_idx on public.recipes ((data->>'shareToken'));

-- Ein einzelnes Rezept über seinen eigenen Link lesen (auch wenn es als privat markiert ist)
create or replace function public.shared_recipe(p_token text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object('recipe', r.data - 'shareToken', 'from', s.name)
  from public.recipes r
  left join public.shares s on s.owner = r.owner
  where length(p_token) >= 20
    and r.data->>'shareToken' = p_token
    and not r.deleted
  limit 1;
$$;
revoke all on function public.shared_recipe(text) from public;
grant execute on function public.shared_recipe(text) to anon, authenticated;

-- Rezeptbuch-Link: die Einzel-Links der Rezepte nicht mitliefern
create or replace function public.shared_book(p_token text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'name', s.name,
    'recipes', coalesce((
      select jsonb_agg(r.data - 'shareToken' order by r.updated_at desc)
      from public.recipes r
      where r.owner = s.owner
        and not r.deleted
        and coalesce((r.data->>'private')::boolean, false) = false
    ), '[]'::jsonb)
  )
  from public.shares s
  where s.token = p_token and length(p_token) >= 20;
$$;
revoke all on function public.shared_book(text) from public;
grant execute on function public.shared_book(text) to anon, authenticated;
