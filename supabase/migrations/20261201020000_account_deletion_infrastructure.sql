-- Account deletion infrastructure migration for Loopin (Priority 1).
begin;

-- 1. Track idempotent account deletion requests and partial-failure state
create table if not exists public.account_deletion_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique,
  status text not null default 'requested'
    check (status in ('requested', 'processing', 'blocked_active_orders', 'failed', 'completed')),
  step text not null default 'init',
  last_error text,
  retry_count integer not null default 0,
  requested_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  completed_at timestamptz
);

alter table public.account_deletion_requests enable row level security;
revoke all on public.account_deletion_requests from public, anon, authenticated;
grant select on public.account_deletion_requests to authenticated;

drop policy if exists "deletion_requests_select_own_or_admin" on public.account_deletion_requests;
create policy "deletion_requests_select_own_or_admin"
  on public.account_deletion_requests
  for select
  to authenticated
  using (
    (select auth.uid()) = user_id
    or public.is_active_admin()
  );

-- 2. Allow orders to retain anonymized transaction snapshots after account/listing deletion
alter table public.orders
  alter column buyer_id drop not null,
  alter column seller_id drop not null,
  alter column product_id drop not null;

alter table public.orders
  drop constraint if exists orders_buyer_id_fkey,
  drop constraint if exists orders_seller_id_fkey,
  drop constraint if exists orders_product_id_fkey;

alter table public.orders
  add constraint orders_buyer_id_fkey
    foreign key (buyer_id) references public.profiles (id) on delete set null,
  add constraint orders_seller_id_fkey
    foreign key (seller_id) references public.profiles (id) on delete set null,
  add constraint orders_product_id_fkey
    foreign key (product_id) references public.products (id) on delete set null;

-- 3. Trusted DB cleanup routine called only by Edge Function (service_role)
create or replace function public.execute_account_deletion_db_cleanup(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_active_orders integer;
  v_deleted_products integer := 0;
  v_deleted_wishlist integer := 0;
  v_anonymized_orders integer := 0;
begin
  if p_user_id is null then
    raise exception 'user_id_required';
  end if;

  -- Safety gate: never delete account if non-final (active) orders exist
  select count(*)
    into v_active_orders
    from public.orders o
   where (o.buyer_id = p_user_id or o.seller_id = p_user_id)
     and o.status not in ('completed', 'cancelled');

  if v_active_orders > 0 then
    raise exception 'active_orders_exist';
  end if;

  -- 1. Delete wishlist items owned by user
  delete from public.wishlist_items where user_id = p_user_id;
  get diagnostics v_deleted_wishlist = row_count;

  -- 2. Anonymize finalized orders while preserving transaction snapshot
  update public.orders
     set buyer_id = case when buyer_id = p_user_id then null else buyer_id end,
         shipping_address = case when buyer_id = p_user_id then null else shipping_address end,
         notes = case when buyer_id = p_user_id then null else notes end,
         seller_id = case when seller_id = p_user_id then null else seller_id end,
         product_id = case
           when product_id in (select id from public.products where seller_id = p_user_id)
             then null
           else product_id
         end,
         updated_at = now()
   where buyer_id = p_user_id
      or seller_id = p_user_id
      or product_id in (select id from public.products where seller_id = p_user_id);
  get diagnostics v_anonymized_orders = row_count;

  -- 3. Anonymize reports references (keep moderation audit trail without PII)
  update public.reports
     set reported_user_id = null,
         updated_at = now()
   where reported_user_id = p_user_id;

  update public.reports
     set handled_by = null,
         updated_at = now()
   where handled_by = p_user_id;

  delete from public.reports where reporter_id = p_user_id;

  -- 4. Delete seller contacts
  delete from public.seller_contacts where id = p_user_id;

  -- 5. Delete product images & products owned by user
  delete from public.product_images
   where product_id in (select id from public.products where seller_id = p_user_id);

  delete from public.products where seller_id = p_user_id;
  get diagnostics v_deleted_products = row_count;

  -- 6. Clear moderation actor references on profiles/products if user was admin
  update public.profiles
     set status_changed_by = null
   where status_changed_by = p_user_id;

  update public.products
     set moderated_by = null
   where moderated_by = p_user_id;

  -- 7. Delete user profile
  delete from public.profiles where id = p_user_id;

  return jsonb_build_object(
    'deleted_wishlist', v_deleted_wishlist,
    'anonymized_orders', v_anonymized_orders,
    'deleted_products', v_deleted_products
  );
end;
$$;

revoke all on function public.execute_account_deletion_db_cleanup(uuid) from public, anon, authenticated;
grant execute on function public.execute_account_deletion_db_cleanup(uuid) to service_role;

commit;
