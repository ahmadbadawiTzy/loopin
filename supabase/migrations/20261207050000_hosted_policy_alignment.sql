begin;

-- Auth hooks and vetted SECURITY DEFINER operations own identity and status fields.
create or replace function public.protect_sensitive_profile_fields()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
begin
  if current_user not in ('authenticated', 'anon') then
    return new;
  end if;

  if tg_op = 'INSERT' then
    if new.id is distinct from auth.uid()
        or new.role is distinct from 'user'
        or new.account_status is distinct from 'active'
        or new.status_reason is not null
        or new.status_changed_by is not null
        or new.status_changed_at is not null then
      raise insufficient_privilege using message = 'Kolom keamanan profil dikelola oleh server.';
    end if;
  elsif new.id is distinct from old.id
      or new.role is distinct from old.role
      or new.account_status is distinct from old.account_status
      or new.status_reason is distinct from old.status_reason
      or new.status_changed_by is distinct from old.status_changed_by
      or new.status_changed_at is distinct from old.status_changed_at then
    raise insufficient_privilege using message = 'Kolom keamanan profil dikelola oleh server.';
  end if;

  return new;
end;
$$;

drop trigger if exists trigger_protect_profile_fields on public.profiles;
create trigger trigger_protect_profile_fields before insert or update on public.profiles
for each row execute function public.protect_sensitive_profile_fields();

revoke execute on function public.protect_sensitive_profile_fields() from public, anon, authenticated;
revoke delete on public.profiles from public, anon, authenticated;
drop policy if exists "Users can delete their own profile" on public.profiles;
drop policy if exists "Admins can update any profile" on public.profiles;

drop policy if exists "Admins can view and insert admin logs" on public.admin_logs;
alter table public.admin_logs enable row level security;
create policy loopin_admin_logs_read on public.admin_logs for select to authenticated
using (public.is_active_admin());
revoke insert, update, delete, truncate on public.admin_logs from public, anon, authenticated;

drop policy if exists "Admins can view all orders" on public.orders;
create policy loopin_orders_read_admin on public.orders for select to authenticated
using (public.is_active_admin());

-- Keep legacy definitions for metadata and rollback. Current clients use manual RPCs.
revoke execute on function public.create_marketplace_order(uuid, text, text) from public, anon, authenticated;
revoke execute on function public.update_order_status(uuid, text, text) from public, anon, authenticated;
revoke execute on function public.buyer_select_payment_method(uuid, uuid) from public, anon;
revoke execute on function public.buyer_submit_payment_proof(uuid, uuid, text, integer, timestamptz, text) from public, anon;
revoke execute on function public.seller_verify_payment(uuid, boolean, text) from public, anon;
revoke execute on function public.buyer_cancel_pending_order(uuid, text) from public, anon;
revoke execute on function public.record_manual_refund_confirmation(uuid, text, text) from public, anon;

drop policy if exists payment_proofs_bucket_insert on storage.objects;
create policy payment_proofs_bucket_insert on storage.objects for insert to authenticated
with check (
  bucket_id = 'payment-proofs'
  and cardinality(storage.foldername(name)) = 2
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (
    select 1 from public.orders o
    where o.id::text = (storage.foldername(name))[2]
      and o.buyer_id = (select auth.uid())
      and o.status in ('waiting_payment', 'pending_payment', 'payment_rejected')
  )
);

drop policy if exists evidence_insert_own_order_folder on storage.objects;
create policy evidence_insert_own_order_folder on storage.objects for insert to authenticated
with check (
  bucket_id = 'evidence'
  and cardinality(storage.foldername(name)) = 2
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (
    select 1 from public.orders o
    where o.id::text = (storage.foldername(name))[2]
      and ((select auth.uid()) in (o.seller_id, o.buyer_id) or public.is_active_admin())
  )
);

commit;
