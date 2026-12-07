-- Security hardening migration for Loopin (Prioritas 3).
begin;

-- 1. Active admin helper without triggering RLS recursion on public.profiles
create or replace function public.is_active_admin()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'admin'
      and p.account_status = 'active'
  );
$$;

revoke all on function public.is_active_admin() from public;
grant execute on function public.is_active_admin() to authenticated;

-- 2. Public profile view exposing only non-PII attributes for catalog display
create or replace view public.public_profiles as
select
  id,
  full_name,
  city,
  avatar_url,
  created_at
from public.profiles
where account_status = 'active';

revoke all on public.public_profiles from public;
grant select on public.public_profiles to anon, authenticated;

-- 3. Restrict direct SELECT on public.profiles to owner or active admin only
alter table public.profiles enable row level security;

drop policy if exists "Profiles are viewable by everyone" on public.profiles;
drop policy if exists "Public profiles are viewable by everyone" on public.profiles;
drop policy if exists "profiles_select_public" on public.profiles;
drop policy if exists "profiles_select_own_or_admin" on public.profiles;

create policy "profiles_select_own_or_admin"
  on public.profiles
  for select
  to authenticated
  using (
    (select auth.uid()) = id
    or public.is_active_admin()
  );

revoke select on public.profiles from anon;

-- 4. Harden public.products SELECT so anon only sees approved & available listings
alter table public.products enable row level security;

drop policy if exists "Public can view approved products, sellers can view own product" on public.products;
drop policy if exists "Public products are viewable by everyone" on public.products;
drop policy if exists "products_select_public_available" on public.products;
drop policy if exists "products_select_authenticated" on public.products;

create policy "products_select_public_available"
  on public.products
  for select
  to anon
  using (
    status = 'available'
    and moderation_status = 'approved'
  );

create policy "products_select_authenticated"
  on public.products
  for select
  to authenticated
  using (
    (status = 'available' and moderation_status = 'approved')
    or seller_id = (select auth.uid())
    or public.is_active_admin()
  );

-- 5. Harden Storage policies on buckets 'avatars' and 'products'
-- Note: Public bucket file downloads via /storage/v1/object/public/... do not require
-- anonymous directory listing (SELECT on storage.objects).
drop policy if exists "Avatars are publicly accessible" on storage.objects;
drop policy if exists "Product photos are publicly accessible" on storage.objects;
drop policy if exists "Avatar images are publicly accessible" on storage.objects;
drop policy if exists "Product images are publicly accessible" on storage.objects;
drop policy if exists "storage_objects_select_own_or_admin" on storage.objects;

create policy "storage_objects_select_own_or_admin"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id in ('avatars', 'products')
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_active_admin()
    )
  );

-- 6. Fix mutable search_path & restrict RPC exposure on SECURITY DEFINER functions
alter function public.handle_new_user() set search_path = public, pg_temp;
alter function public.check_seller_is_not_admin() set search_path = public, pg_temp;
alter function public.protect_sensitive_profile_fields() set search_path = public, pg_temp;
alter function public.enforce_product_rules_and_anti_spam() set search_path = public, pg_temp;
alter function public.enforce_product_update_rules() set search_path = public, pg_temp;

revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.check_seller_is_not_admin() from public, anon, authenticated;
revoke all on function public.protect_sensitive_profile_fields() from public, anon, authenticated;
revoke all on function public.enforce_product_rules_and_anti_spam() from public, anon, authenticated;
revoke all on function public.enforce_product_update_rules() from public, anon, authenticated;
revoke all on function public.rls_auto_enable() from public, anon, authenticated;

revoke all on function public.create_marketplace_order(uuid, text, text) from public, anon;
grant execute on function public.create_marketplace_order(uuid, text, text) to authenticated;

revoke all on function public.update_order_status(uuid, text, text) from public, anon;
grant execute on function public.update_order_status(uuid, text, text) to authenticated;

commit;
