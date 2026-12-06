-- ============================================================
-- Rezeptbuch – Update 1.3: einzelne Rezepte per Link teilen
-- Einmal im Supabase SQL Editor ausführen ("Run").
-- ============================================================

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
