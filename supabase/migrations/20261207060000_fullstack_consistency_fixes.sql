-- ============================================================================
-- LOOPIN FULL-STACK CONSISTENCY FIXES
-- Idempotent migration aligning check constraints, categories.slug, and
-- trigger function search_path hardening across local & hosted databases.
-- ============================================================================

begin;

-- 1. Align products check constraints with AppConstants & loopin_admin_action
alter table public.products drop constraint if exists products_moderation_status_check;
alter table public.products add constraint products_moderation_status_check
  check (moderation_status in ('pending', 'approved', 'rejected', 'suspended'));

alter table public.products drop constraint if exists products_status_check;
alter table public.products add constraint products_status_check
  check (status in ('available', 'reserved', 'sold', 'hidden'));

-- 2. Backfill categories.slug where null/blank so Category.fromMap & admin_categories stay consistent
update public.categories
set slug = id,
    updated_at = now()
where slug is null or trim(slug) = '';

-- 3. Harden trigger/helper function search_path and revoke direct RPC execution on triggers
do $$
declare
  v_fn text;
begin
  foreach v_fn in array array[
    'public.handle_new_user()',
    'public.check_seller_is_not_admin()',
    'public.enforce_product_rules_and_anti_spam()',
    'public.enforce_product_update_rules()',
    'public.notify_on_new_message()',
    'public.rls_auto_enable()'
  ]
  loop
    if to_regprocedure(v_fn) is not null then
      execute format('alter function %s set search_path = public, pg_temp', v_fn);
      execute format('revoke all on function %s from public, anon, authenticated', v_fn);
    end if;
  end loop;
end
$$;

commit;
