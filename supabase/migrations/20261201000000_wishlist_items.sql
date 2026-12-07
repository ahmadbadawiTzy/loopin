-- For review. Verify the development catalog schema and its RLS before applying.
begin;

do $migration$
declare
  product_id_type text;
begin
  select pg_catalog.format_type(a.atttypid, a.atttypmod)
    into product_id_type
    from pg_catalog.pg_attribute as a
   where a.attrelid = to_regclass('public.products')
     and a.attname = 'id' and not a.attisdropped;

  if product_id_type is null then
    raise exception 'Wishlist requires the existing public.products.id column';
  end if;

  execute format(
    'create table public.wishlist_items (
      user_id uuid not null references auth.users (id) on delete cascade,
      product_id %s not null references public.products (id) on delete cascade,
      created_at timestamptz not null default now(),
      primary key (user_id, product_id)
    )', product_id_type
  );
end
$migration$;

create index wishlist_items_product_idx on public.wishlist_items (product_id);

alter table public.wishlist_items enable row level security;
revoke all on public.wishlist_items from public, anon, authenticated;
grant select, delete on public.wishlist_items to authenticated;
grant insert (user_id, product_id) on public.wishlist_items to authenticated;

create policy wishlist_items_select_own on public.wishlist_items
  for select to authenticated using ((select auth.uid()) = user_id);

create policy wishlist_items_insert_own on public.wishlist_items
  for insert to authenticated with check (
    (select auth.uid()) = user_id
    and exists (
      select 1 from public.products as p where p.id = wishlist_items.product_id
    )
  );

create policy wishlist_items_delete_own on public.wishlist_items
  for delete to authenticated using ((select auth.uid()) = user_id);

commit;
