-- ============================================================================
-- LOOPIN PHASE 0: MANUAL PAYMENT SYSTEM & CRITICAL P0/P1 FIXES
-- Non-destructive, idempotent migration
-- ============================================================================

begin;

-- 1. Seller Payment Methods (Modular: QRIS, Bank Transfer, E-Wallet, dll)
create table if not exists public.seller_payment_methods (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete cascade,
  method_type text not null check (method_type in ('qris', 'bank_transfer', 'e_wallet', 'other')),
  method_name text not null,
  bank_name text,
  account_number text,
  account_holder text,
  qris_image_path text,
  instructions text,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_seller_payment_methods_seller
  on public.seller_payment_methods(seller_id, is_active, sort_order);

alter table public.seller_payment_methods enable row level security;

drop policy if exists "seller_payment_methods_select" on public.seller_payment_methods;
create policy "seller_payment_methods_select" on public.seller_payment_methods
  for select to authenticated
  using (
    seller_id = (select auth.uid())
    or is_active = true
    or public.is_active_admin()
  );

drop policy if exists "seller_payment_methods_insert" on public.seller_payment_methods;
create policy "seller_payment_methods_insert" on public.seller_payment_methods
  for insert to authenticated
  with check (
    seller_id = (select auth.uid())
    and not public.is_active_admin()
  );

drop policy if exists "seller_payment_methods_update" on public.seller_payment_methods;
create policy "seller_payment_methods_update" on public.seller_payment_methods
  for update to authenticated
  using (seller_id = (select auth.uid()))
  with check (seller_id = (select auth.uid()));

drop policy if exists "seller_payment_methods_delete" on public.seller_payment_methods;
create policy "seller_payment_methods_delete" on public.seller_payment_methods
  for delete to authenticated
  using (seller_id = (select auth.uid()));

-- 2. Order Items (Modular snapshot table paired with orders)
create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_title text not null,
  product_price integer not null check (product_price >= 0),
  product_image_url text,
  quantity integer not null default 1 check (quantity = 1),
  subtotal integer not null check (subtotal >= 0),
  created_at timestamptz not null default now()
);

create index if not exists idx_order_items_order_id on public.order_items(order_id);
create index if not exists idx_order_items_product_id on public.order_items(product_id);

alter table public.order_items enable row level security;

drop policy if exists "order_items_select_participants" on public.order_items;
create policy "order_items_select_participants" on public.order_items
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_items.order_id
        and (
          o.buyer_id = (select auth.uid())
          or o.seller_id = (select auth.uid())
          or public.is_active_admin()
        )
    )
  );

-- 3. Extend orders & payments for manual payment snapshot + state machine
alter table public.orders
  add column if not exists payment_method_id uuid references public.seller_payment_methods(id) on delete set null,
  add column if not exists payment_method_snapshot jsonb;

alter table public.orders drop constraint if exists orders_status_check;
alter table public.orders add constraint orders_status_check check (
  status in (
    'waiting_payment', 'waiting_confirmation', 'processing', 'shipped',
    'completed', 'cancelled', 'disputed',
    'pending_confirmation', 'confirmed', 'ready_for_pickup', 'rejected',
    'pending_payment', 'payment_verification', 'payment_rejected', 'payment_expired',
    'paid', 'delivered', 'refund_pending', 'refunded'
  )
);

alter table public.payments
  add column if not exists seller_id uuid references public.profiles(id) on delete set null,
  add column if not exists payment_method_id uuid references public.seller_payment_methods(id) on delete set null,
  add column if not exists payment_method_snapshot jsonb,
  add column if not exists verified_by uuid references public.profiles(id) on delete set null,
  add column if not exists verified_at timestamptz,
  add column if not exists rejection_reason text;

alter table public.payments drop constraint if exists payments_status_check;
alter table public.payments add constraint payments_status_check check (
  status in (
    'pending', 'proof_submitted', 'verified', 'paid',
    'rejected', 'expired', 'failed', 'refunded'
  )
);

-- Allow seller to view payments for their orders
drop policy if exists "payments_select_participants" on public.payments;
create policy "payments_select_participants" on public.payments
  for select to authenticated
  using (
    buyer_id = (select auth.uid())
    or seller_id = (select auth.uid())
    or exists (
      select 1 from public.orders o
      where o.id = payments.order_id
        and o.seller_id = (select auth.uid())
    )
    or public.is_active_admin()
  );

-- 4. Payment Proofs table
create table if not exists public.payment_proofs (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references public.payments(id) on delete cascade,
  order_id uuid not null references public.orders(id) on delete cascade,
  buyer_id uuid references public.profiles(id) on delete set null,
  seller_id uuid references public.profiles(id) on delete set null,
  proof_image_path text not null,
  paid_amount integer not null check (paid_amount > 0),
  paid_at timestamptz not null,
  notes text,
  status text not null default 'submitted' check (status in ('submitted', 'verified', 'rejected')),
  verified_by uuid references public.profiles(id) on delete set null,
  verified_at timestamptz,
  rejection_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_payment_proofs_order_id on public.payment_proofs(order_id, created_at desc);
create index if not exists idx_payment_proofs_payment_id on public.payment_proofs(payment_id);
create index if not exists idx_payment_proofs_seller_status on public.payment_proofs(seller_id, status);

alter table public.payment_proofs enable row level security;

drop policy if exists "payment_proofs_select_participants" on public.payment_proofs;
create policy "payment_proofs_select_participants" on public.payment_proofs
  for select to authenticated
  using (
    buyer_id = (select auth.uid())
    or seller_id = (select auth.uid())
    or public.is_active_admin()
  );

-- 5. Private Storage Buckets: payment-proofs & seller-qris
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('payment-proofs', 'payment-proofs', false, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('seller-qris', 'seller-qris', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists "payment_proofs_bucket_insert" on storage.objects;
create policy "payment_proofs_bucket_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "payment_proofs_bucket_select" on storage.objects;
create policy "payment_proofs_bucket_select" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'payment-proofs'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_active_admin()
      or exists (
        select 1 from public.orders o
        where o.id::text = (storage.foldername(objects.name))[2]
          and (o.buyer_id = (select auth.uid()) or o.seller_id = (select auth.uid()))
      )
    )
  );

drop policy if exists "seller_qris_bucket_insert" on storage.objects;
create policy "seller_qris_bucket_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'seller-qris'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "seller_qris_bucket_update" on storage.objects;
create policy "seller_qris_bucket_update" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'seller-qris'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "seller_qris_bucket_delete" on storage.objects;
create policy "seller_qris_bucket_delete" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'seller-qris'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "seller_qris_bucket_select" on storage.objects;
create policy "seller_qris_bucket_select" on storage.objects
  for select to authenticated
  using (bucket_id = 'seller-qris');

-- 6. P1 Fix: Add ON DELETE SET NULL for 7 FKs referencing profiles(id) so account deletion is never blocked
alter table public.shipment_evidence alter column uploaded_by drop not null;
alter table public.shipment_evidence drop constraint if exists shipment_evidence_uploaded_by_fkey;
alter table public.shipment_evidence add constraint shipment_evidence_uploaded_by_fkey
  foreign key (uploaded_by) references public.profiles(id) on delete set null;

alter table public.delivery_confirmations alter column confirmed_by drop not null;
alter table public.delivery_confirmations drop constraint if exists delivery_confirmations_confirmed_by_fkey;
alter table public.delivery_confirmations add constraint delivery_confirmations_confirmed_by_fkey
  foreign key (confirmed_by) references public.profiles(id) on delete set null;

alter table public.order_disputes alter column buyer_id drop not null;
alter table public.order_disputes drop constraint if exists order_disputes_buyer_id_fkey;
alter table public.order_disputes add constraint order_disputes_buyer_id_fkey
  foreign key (buyer_id) references public.profiles(id) on delete set null;

alter table public.order_disputes alter column seller_id drop not null;
alter table public.order_disputes drop constraint if exists order_disputes_seller_id_fkey;
alter table public.order_disputes add constraint order_disputes_seller_id_fkey
  foreign key (seller_id) references public.profiles(id) on delete set null;

alter table public.order_disputes drop constraint if exists order_disputes_resolved_by_fkey;
alter table public.order_disputes add constraint order_disputes_resolved_by_fkey
  foreign key (resolved_by) references public.profiles(id) on delete set null;

alter table public.order_timeline drop constraint if exists order_timeline_actor_id_fkey;
alter table public.order_timeline add constraint order_timeline_actor_id_fkey
  foreign key (actor_id) references public.profiles(id) on delete set null;

alter table public.payout_requests drop constraint if exists payout_requests_processed_by_fkey;
alter table public.payout_requests add constraint payout_requests_processed_by_fkey
  foreign key (processed_by) references public.profiles(id) on delete set null;

-- Revoke anon execute on legacy SECURITY DEFINER RPCs
revoke execute on function public.create_marketplace_order(uuid, text, text) from anon;
revoke execute on function public.update_order_status(uuid, text, text) from anon;

-- 7. Updated checkout_cart_or_items (Multi-Seller: 1 sub-order + 1 payment per seller item, snapshot payment method)
create or replace function public.checkout_cart_or_items(
  p_product_ids uuid[],
  p_recipient_name text,
  p_recipient_phone text,
  p_shipping_address text,
  p_courier text,
  p_payment_method text,
  p_notes text default null,
  p_idempotency_key text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_buyer_id uuid := auth.uid();
  v_group_id uuid := gen_random_uuid();
  v_expires_at timestamptz := now() + interval '24 hours';
  v_order_ids uuid[] := '{}';
  v_payment_refs text[] := '{}';
  v_total_all integer := 0;
  v_shipping_cost integer := 15000;
  v_service_fee integer := 2500;
  v_prod record;
  v_pm record;
  v_pm_snapshot jsonb;
  v_order_id uuid;
  v_order_number text;
  v_img_url text;
  v_subtotal integer;
  v_total integer;
  v_ext_ref text;
  v_idem text;
  v_existing_group uuid;
begin
  if v_buyer_id is null then
    raise exception 'Unauthorized';
  end if;

  if p_product_ids is null or array_length(p_product_ids, 1) is null then
    raise exception 'Daftar produk checkout tidak boleh kosong';
  end if;

  if coalesce(trim(p_recipient_name), '') = '' or coalesce(trim(p_shipping_address), '') = '' then
    raise exception 'Nama penerima dan alamat wajib diisi';
  end if;

  -- Idempotency check
  if p_idempotency_key is not null and trim(p_idempotency_key) <> '' then
    select checkout_group_id into v_existing_group
    from public.payments
    where idempotency_key like trim(p_idempotency_key) || '%'
      and buyer_id = v_buyer_id
    limit 1;

    if v_existing_group is not null then
      select array_agg(id order by created_at), coalesce(sum(total_amount), 0)
      into v_order_ids, v_total_all
      from public.orders
      where checkout_group_id = v_existing_group and buyer_id = v_buyer_id;

      select array_agg(external_reference order by created_at)
      into v_payment_refs
      from public.payments
      where checkout_group_id = v_existing_group and buyer_id = v_buyer_id;

      return jsonb_build_object(
        'checkout_group_id', v_existing_group,
        'order_ids', coalesce(to_jsonb(v_order_ids), '[]'::jsonb),
        'external_reference', coalesce(v_payment_refs[1], ''),
        'payment_references', coalesce(to_jsonb(v_payment_refs), '[]'::jsonb),
        'total_amount', v_total_all,
        'expires_at', v_expires_at,
        'idempotent', true
      );
    end if;
  end if;

  -- Lock products in deterministic order to avoid deadlocks
  for v_prod in
    select p.*, pr.account_status as seller_account_status
    from public.products p
    join public.profiles pr on pr.id = p.seller_id
    where p.id = any(p_product_ids)
    order by p.id
    for update of p
  loop
    if v_prod.seller_id = v_buyer_id then
      raise exception 'Anda tidak dapat membeli produk milik sendiri (%).', v_prod.title;
    end if;

    if v_prod.seller_account_status <> 'active' then
      raise exception 'Penjual untuk produk "%" sedang tidak aktif.', v_prod.title;
    end if;

    if v_prod.moderation_status <> 'approved' or v_prod.status <> 'available' or coalesce(v_prod.stock_quantity, 1) < 1 then
      raise exception 'Produk "%" sudah terjual atau tidak tersedia.', v_prod.title;
    end if;

    -- Lock product stock
    update public.products
    set status = 'sold',
        stock_quantity = 0,
        updated_at = now()
    where id = v_prod.id;

    select download_url into v_img_url
    from public.product_images
    where product_id = v_prod.id
    order by sort_order asc
    limit 1;

    -- Pick default active payment method for this seller (if configured)
    v_pm := null;
    v_pm_snapshot := null;
    select * into v_pm
    from public.seller_payment_methods
    where seller_id = v_prod.seller_id and is_active = true
    order by sort_order asc, created_at asc
    limit 1;

    if v_pm.id is not null then
      v_pm_snapshot := jsonb_build_object(
        'id', v_pm.id,
        'method_type', v_pm.method_type,
        'method_name', v_pm.method_name,
        'bank_name', v_pm.bank_name,
        'account_number', v_pm.account_number,
        'account_holder', v_pm.account_holder,
        'qris_image_path', v_pm.qris_image_path,
        'instructions', v_pm.instructions
      );
    end if;

    v_subtotal := v_prod.price;
    v_total := v_subtotal + v_shipping_cost + v_service_fee;
    v_total_all := v_total_all + v_total;
    v_order_number := 'LPN-' || to_char(now(), 'YYMMDD') || '-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6));
    v_ext_ref := 'PAY-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
    v_idem := case
      when p_idempotency_key is not null and trim(p_idempotency_key) <> ''
      then trim(p_idempotency_key) || ':' || v_prod.id::text
      else null
    end;

    insert into public.orders (
      order_number, product_id, buyer_id, seller_id,
      product_title, product_price, product_image_url, quantity,
      subtotal, total_amount, payment_method, payment_method_id, payment_method_snapshot,
      shipping_address, recipient_name, recipient_phone, courier,
      shipping_cost, service_fee, discount_amount,
      notes, status, checkout_group_id, payment_expires_at
    ) values (
      v_order_number, v_prod.id, v_buyer_id, v_prod.seller_id,
      v_prod.title, v_prod.price, v_img_url, 1,
      v_subtotal, v_total, coalesce(v_pm.method_type, p_payment_method, 'manual_transfer'),
      v_pm.id, v_pm_snapshot,
      trim(p_shipping_address), trim(p_recipient_name), trim(p_recipient_phone),
      coalesce(nullif(trim(p_courier), ''), 'JNE'),
      v_shipping_cost, v_service_fee, 0,
      p_notes, 'waiting_payment', v_group_id, v_expires_at
    ) returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, product_title, product_price, product_image_url, quantity, subtotal
    ) values (
      v_order_id, v_prod.id, v_prod.title, v_prod.price, v_img_url, 1, v_subtotal
    );

    insert into public.payments (
      order_id, checkout_group_id, buyer_id, seller_id, provider,
      external_reference, idempotency_key, amount, status,
      payment_method_id, payment_method_snapshot, expires_at
    ) values (
      v_order_id, v_group_id, v_buyer_id, v_prod.seller_id, 'manual',
      v_ext_ref, v_idem, v_total, 'pending',
      v_pm.id, v_pm_snapshot, v_expires_at
    );

    insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
    values (
      v_order_id, v_buyer_id, 'buyer', 'waiting_payment',
      'Pesanan dibuat',
      'Silakan transfer sesuai metode pembayaran penjual dan unggah bukti pembayaran.'
    );

    v_order_ids := array_append(v_order_ids, v_order_id);
    v_payment_refs := array_append(v_payment_refs, v_ext_ref);
  end loop;

  if coalesce(array_length(v_order_ids, 1), 0) = 0 then
    raise exception 'Tidak ada produk valid untuk di-checkout';
  end if;

  -- Clean cart items for this buyer
  delete from public.cart_items ci
  using public.carts c
  where ci.cart_id = c.id
    and c.user_id = v_buyer_id
    and ci.product_id = any(p_product_ids);

  return jsonb_build_object(
    'checkout_group_id', v_group_id,
    'order_ids', to_jsonb(v_order_ids),
    'external_reference', v_payment_refs[1],
    'payment_references', to_jsonb(v_payment_refs),
    'total_amount', v_total_all,
    'expires_at', v_expires_at,
    'idempotent', false
  );
end;
$$;

-- 8. Buyer selects / switches seller payment method before submitting proof
create or replace function public.buyer_select_payment_method(
  p_order_id uuid,
  p_payment_method_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_pm public.seller_payment_methods%rowtype;
  v_snapshot jsonb;
begin
  if v_uid is null then raise exception 'Unauthorized'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.id is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_order.buyer_id <> v_uid then raise exception 'Forbidden'; end if;
  if v_order.status not in ('waiting_payment', 'pending_payment', 'payment_rejected') then
    raise exception 'Metode pembayaran tidak dapat diubah pada status %', v_order.status;
  end if;

  select * into v_pm
  from public.seller_payment_methods
  where id = p_payment_method_id and seller_id = v_order.seller_id and is_active = true;

  if v_pm.id is null then
    raise exception 'Metode pembayaran penjual tidak ditemukan atau sedang nonaktif';
  end if;

  v_snapshot := jsonb_build_object(
    'id', v_pm.id,
    'method_type', v_pm.method_type,
    'method_name', v_pm.method_name,
    'bank_name', v_pm.bank_name,
    'account_number', v_pm.account_number,
    'account_holder', v_pm.account_holder,
    'qris_image_path', v_pm.qris_image_path,
    'instructions', v_pm.instructions
  );

  update public.orders
  set payment_method = v_pm.method_type,
      payment_method_id = v_pm.id,
      payment_method_snapshot = v_snapshot,
      updated_at = now()
  where id = v_order.id;

  update public.payments
  set payment_method_id = v_pm.id,
      payment_method_snapshot = v_snapshot,
      updated_at = now()
  where order_id = v_order.id;

  return v_snapshot;
end;
$$;

-- 9. Buyer submits manual payment proof -> waiting_confirmation
create or replace function public.buyer_submit_payment_proof(
  p_order_id uuid,
  p_payment_method_id uuid,
  p_proof_image_path text,
  p_paid_amount integer,
  p_paid_at timestamptz,
  p_notes text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_payment public.payments%rowtype;
  v_pm public.seller_payment_methods%rowtype;
  v_snapshot jsonb;
  v_proof_id uuid;
begin
  if v_uid is null then raise exception 'Unauthorized'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.id is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_order.buyer_id <> v_uid then raise exception 'Forbidden'; end if;

  if v_order.status not in ('waiting_payment', 'pending_payment', 'payment_rejected') then
    raise exception 'Bukti pembayaran tidak dapat diunggah pada status %', v_order.status;
  end if;

  if v_order.payment_expires_at is not null and v_order.payment_expires_at < now() then
    raise exception 'Batas waktu pembayaran telah berakhir.';
  end if;

  if coalesce(trim(p_proof_image_path), '') = '' then
    raise exception 'Foto bukti pembayaran wajib diunggah';
  end if;

  if p_paid_amount is null or p_paid_amount <> v_order.total_amount then
    raise exception 'Nominal pembayaran harus sesuai dengan total tagihan (%)', v_order.total_amount;
  end if;

  select * into v_payment from public.payments where order_id = v_order.id order by created_at desc limit 1 for update;
  if v_payment.id is null then
    raise exception 'Data pembayaran pesanan tidak ditemukan';
  end if;

  if p_payment_method_id is not null then
    select * into v_pm from public.seller_payment_methods
    where id = p_payment_method_id and seller_id = v_order.seller_id and is_active = true;
    if v_pm.id is null then
      raise exception 'Metode pembayaran tidak valid atau nonaktif';
    end if;
    v_snapshot := jsonb_build_object(
      'id', v_pm.id,
      'method_type', v_pm.method_type,
      'method_name', v_pm.method_name,
      'bank_name', v_pm.bank_name,
      'account_number', v_pm.account_number,
      'account_holder', v_pm.account_holder,
      'qris_image_path', v_pm.qris_image_path,
      'instructions', v_pm.instructions
    );
  else
    v_snapshot := coalesce(v_order.payment_method_snapshot, v_payment.payment_method_snapshot);
  end if;

  insert into public.payment_proofs (
    payment_id, order_id, buyer_id, seller_id,
    proof_image_path, paid_amount, paid_at, notes, status
  ) values (
    v_payment.id, v_order.id, v_uid, v_order.seller_id,
    trim(p_proof_image_path), p_paid_amount, coalesce(p_paid_at, now()), p_notes, 'submitted'
  ) returning id into v_proof_id;

  update public.payments
  set status = 'proof_submitted',
      payment_method_id = coalesce(p_payment_method_id, payment_method_id),
      payment_method_snapshot = coalesce(v_snapshot, payment_method_snapshot),
      rejection_reason = null,
      updated_at = now()
  where id = v_payment.id;

  update public.orders
  set status = 'waiting_confirmation',
      payment_method_id = coalesce(p_payment_method_id, payment_method_id),
      payment_method_snapshot = coalesce(v_snapshot, payment_method_snapshot),
      rejection_reason = null,
      updated_at = now()
  where id = v_order.id;

  insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
  values (
    v_order.id, v_uid, 'buyer', 'waiting_confirmation',
    'Bukti pembayaran diunggah',
    'Menunggu penjual memeriksa mutasi dan mengonfirmasi pembayaran.'
  );

  insert into public.notifications (user_id, type, title, body, reference_id)
  values (
    v_order.seller_id, 'waiting_confirmation',
    'Bukti pembayaran masuk',
    'Pembeli mengunggah bukti pembayaran untuk pesanan ' || v_order.order_number || '. Periksa mutasi Anda lalu konfirmasi.',
    v_order.id
  );

  return v_proof_id;
end;
$$;

-- 10. Seller verifies or rejects manual payment proof -> processing (approved) or waiting_payment (rejected)
create or replace function public.seller_verify_payment(
  p_order_id uuid,
  p_approved boolean,
  p_reason text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_payment public.payments%rowtype;
  v_proof public.payment_proofs%rowtype;
begin
  if v_uid is null then raise exception 'Unauthorized'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.id is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_order.seller_id <> v_uid then raise exception 'Forbidden'; end if;
  if v_order.status not in ('waiting_confirmation', 'payment_verification') then
    raise exception 'Pembayaran tidak dapat diverifikasi pada status %', v_order.status;
  end if;

  select * into v_payment from public.payments where order_id = v_order.id order by created_at desc limit 1 for update;
  if v_payment.id is null then raise exception 'Data pembayaran tidak ditemukan'; end if;

  select * into v_proof from public.payment_proofs where order_id = v_order.id order by created_at desc limit 1 for update;
  if v_proof.id is null then raise exception 'Bukti pembayaran tidak ditemukan'; end if;

  if p_approved then
    update public.payment_proofs
    set status = 'verified', verified_by = v_uid, verified_at = now(), updated_at = now()
    where id = v_proof.id;

    update public.payments
    set status = 'verified', paid_at = now(), verified_by = v_uid, verified_at = now(), updated_at = now()
    where id = v_payment.id;

    update public.orders
    set status = 'processing', paid_at = now(), confirmed_at = now(), rejection_reason = null, updated_at = now()
    where id = v_order.id;

    update public.products
    set status = 'sold', stock_quantity = 0, updated_at = now()
    where id = v_order.product_id;

    insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
    values (
      v_order.id, v_uid, 'seller', 'processing',
      'Pembayaran dikonfirmasi penjual',
      'Penjual telah mengonfirmasi pembayaran masuk dan sedang menyiapkan pengiriman.'
    );

    insert into public.notifications (user_id, type, title, body, reference_id)
    values (
      v_order.buyer_id, 'payment_verified',
      'Pembayaran dikonfirmasi',
      'Pembayaran untuk pesanan ' || v_order.order_number || ' telah dikonfirmasi penjual dan sedang diproses.',
      v_order.id
    );
  else
    if coalesce(trim(p_reason), '') = '' then
      raise exception 'Alasan penolakan bukti pembayaran wajib diisi';
    end if;

    update public.payment_proofs
    set status = 'rejected', verified_by = v_uid, verified_at = now(), rejection_reason = trim(p_reason), updated_at = now()
    where id = v_proof.id;

    update public.payments
    set status = 'rejected', verified_by = v_uid, verified_at = now(), rejection_reason = trim(p_reason), updated_at = now()
    where id = v_payment.id;

    update public.orders
    set status = 'waiting_payment', rejection_reason = trim(p_reason), updated_at = now()
    where id = v_order.id;

    insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
    values (
      v_order.id, v_uid, 'seller', 'waiting_payment',
      'Bukti pembayaran ditolak',
      trim(p_reason)
    );

    insert into public.notifications (user_id, type, title, body, reference_id)
    values (
      v_order.buyer_id, 'payment_rejected',
      'Bukti pembayaran ditolak',
      'Bukti pembayaran pesanan ' || v_order.order_number || ' ditolak: ' || trim(p_reason) || '. Silakan unggah ulang.',
      v_order.id
    );
  end if;
end;
$$;

-- 11. Buyer cancels waiting_payment order and releases stock
create or replace function public.buyer_cancel_pending_order(
  p_order_id uuid,
  p_reason text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
begin
  if v_uid is null then raise exception 'Unauthorized'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.id is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_order.buyer_id <> v_uid then raise exception 'Forbidden'; end if;
  if v_order.status not in ('waiting_payment', 'pending_payment', 'payment_rejected') then
    raise exception 'Pesanan hanya dapat dibatalkan saat menunggu pembayaran';
  end if;

  update public.orders
  set status = 'cancelled',
      cancellation_reason = coalesce(nullif(trim(p_reason), ''), 'Dibatalkan oleh pembeli'),
      updated_at = now()
  where id = v_order.id;

  update public.payments
  set status = 'failed', updated_at = now()
  where order_id = v_order.id and status in ('pending', 'rejected');

  if v_order.product_id is not null then
    update public.products
    set status = 'available', stock_quantity = 1, updated_at = now()
    where id = v_order.product_id;
  end if;

  insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
  values (
    v_order.id, v_uid, 'buyer', 'cancelled',
    'Pesanan dibatalkan',
    coalesce(nullif(trim(p_reason), ''), 'Dibatalkan oleh pembeli sebelum pembayaran terkonfirmasi.')
  );
end;
$$;

-- 12. Auto-expire overdue unpaid orders -> cancelled & release stock
create or replace function public.expire_overdue_manual_payments()
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_count integer := 0;
  v_order record;
begin
  for v_order in
    select * from public.orders
    where status in ('waiting_payment', 'pending_payment', 'payment_rejected')
      and payment_expires_at is not null
      and payment_expires_at < now()
    for update skip locked
  loop
    update public.orders
    set status = 'cancelled',
        cancellation_reason = 'Batas waktu pembayaran telah berakhir',
        updated_at = now()
    where id = v_order.id;

    update public.payments
    set status = 'expired', updated_at = now()
    where order_id = v_order.id and status in ('pending', 'rejected');

    if v_order.product_id is not null then
      update public.products
      set status = 'available', stock_quantity = 1, updated_at = now()
      where id = v_order.product_id and status = 'sold';
    end if;

    insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
    values (
      v_order.id, null, 'system', 'cancelled',
      'Pesanan dibatalkan otomatis',
      'Batas waktu pembayaran berakhir. Stok produk dikembalikan.'
    );

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

-- 13. Auto-complete shipped (or legacy delivered) orders past inspection window (no wallet/escrow)
create or replace function public.auto_complete_delivered_orders()
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_count integer := 0;
  v_order record;
begin
  for v_order in
    select * from public.orders
    where (
      (status = 'delivered' and inspection_deadline_at is not null and inspection_deadline_at < now())
      or (status = 'shipped' and shipped_at is not null and shipped_at < now() - interval '7 days')
    )
      and not exists (
        select 1 from public.order_disputes d
        where d.order_id = orders.id and d.status in ('open', 'under_review')
      )
    for update skip locked
  loop
    update public.orders
    set status = 'completed',
        delivered_at = coalesce(delivered_at, now()),
        completed_at = now(),
        updated_at = now()
    where id = v_order.id;

    insert into public.delivery_confirmations (order_id, confirmed_by, notes)
    values (v_order.id, null, 'Diselesaikan otomatis setelah batas waktu penerimaan berakhir.')
    on conflict (order_id) do nothing;

    insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
    values (
      v_order.id, null, 'system', 'completed',
      'Pesanan selesai otomatis',
      'Batas waktu konfirmasi penerimaan berakhir tanpa sengketa.'
    );

    insert into public.notifications (user_id, type, title, body, reference_id)
    values (
      v_order.seller_id, 'order_completed',
      'Pesanan selesai otomatis',
      'Pesanan ' || v_order.order_number || ' otomatis diselesaikan sistem.',
      v_order.id
    );

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

-- 14. Retire legacy gateway, intermediate-delivered, and wallet/payout RPCs
revoke all on function public.process_payment_webhook(text, text, jsonb) from public, anon, authenticated, service_role;
drop function if exists public.process_payment_webhook(text, text, jsonb);

revoke all on function public.seller_process_order(uuid) from public, anon, authenticated;
drop function if exists public.seller_process_order(uuid);

revoke all on function public.mark_order_delivered(uuid, text, text) from public, anon, authenticated;
drop function if exists public.mark_order_delivered(uuid, text, text);

revoke all on function public.request_seller_payout(integer) from public, anon, authenticated;
drop function if exists public.request_seller_payout(integer);

revoke all on function public.admin_process_payout(uuid, text, text) from public, anon, authenticated;
drop function if exists public.admin_process_payout(uuid, text, text);

-- 15. Buyer confirms delivery -> completed (direct payment, no escrow/wallet)
drop function if exists public.buyer_confirm_delivery(uuid, text);
create function public.buyer_confirm_delivery(
  p_order_id uuid,
  p_notes text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
begin
  if v_uid is null then raise exception 'Unauthorized'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.id is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_order.buyer_id <> v_uid then raise exception 'Forbidden'; end if;
  if v_order.status not in ('shipped', 'delivered') then
    raise exception 'Pesanan belum dapat dikonfirmasi selesai pada status %', v_order.status;
  end if;

  update public.orders
  set status = 'completed',
      delivered_at = coalesce(delivered_at, now()),
      completed_at = now(),
      updated_at = now()
  where id = v_order.id;

  insert into public.delivery_confirmations (order_id, confirmed_by, notes)
  values (v_order.id, v_uid, p_notes)
  on conflict (order_id) do nothing;

  insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
  values (
    v_order.id, v_uid, 'buyer', 'completed',
    'Transaksi selesai',
    'Pembeli mengonfirmasi barang diterima dengan baik.'
  );

  insert into public.notifications (user_id, type, title, body, reference_id)
  values (
    v_order.seller_id, 'order_completed',
    'Transaksi selesai',
    'Pembeli mengonfirmasi pesanan ' || v_order.order_number || ' telah diterima.',
    v_order.id
  );
end;
$$;

-- 16. Enforce tracking number + 3 shipment evidence photos before shipped
drop function if exists public.seller_submit_shipment(uuid, text, text, text, text, text);
create function public.seller_submit_shipment(
  p_order_id uuid,
  p_courier text,
  p_tracking_number text,
  p_pre_pack_path text,
  p_packed_path text,
  p_label_path text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders%rowtype;
  v_shipment_id uuid;
begin
  if v_uid is null then raise exception 'Unauthorized'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.id is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_order.seller_id <> v_uid then raise exception 'Forbidden'; end if;
  if v_order.status not in ('processing', 'paid') then
    raise exception 'Pesanan belum siap dikirim (status saat ini: %)', v_order.status;
  end if;

  if coalesce(trim(p_tracking_number), '') = '' then
    raise exception 'Nomor resi pengiriman wajib diisi';
  end if;

  if coalesce(trim(p_pre_pack_path), '') = '' or coalesce(trim(p_packed_path), '') = '' or coalesce(trim(p_label_path), '') = '' then
    raise exception 'Ketiga foto bukti pengiriman wajib diunggah';
  end if;

  insert into public.shipments (order_id, courier, tracking_number, status, handover_at)
  values (v_order.id, coalesce(nullif(trim(p_courier), ''), v_order.courier, 'JNE'), trim(p_tracking_number), 'shipped', now())
  on conflict (order_id) do update
  set courier = excluded.courier,
      tracking_number = excluded.tracking_number,
      status = 'shipped',
      handover_at = now(),
      updated_at = now()
  returning id into v_shipment_id;

  insert into public.shipment_evidence (shipment_id, order_id, stage, storage_path, uploaded_by)
  values
    (v_shipment_id, v_order.id, 'pre_pack', trim(p_pre_pack_path), v_uid),
    (v_shipment_id, v_order.id, 'packed', trim(p_packed_path), v_uid),
    (v_shipment_id, v_order.id, 'shipping_label', trim(p_label_path), v_uid);

  update public.orders
  set status = 'shipped',
      courier = coalesce(nullif(trim(p_courier), ''), v_order.courier, 'JNE'),
      shipped_at = now(),
      updated_at = now()
  where id = v_order.id;

  insert into public.order_timeline (order_id, actor_id, actor_role, status, title, description)
  values (
    v_order.id, v_uid, 'seller', 'shipped',
    'Barang dikirim',
    'Resi ' || trim(p_tracking_number) || ' (' || coalesce(nullif(trim(p_courier), ''), v_order.courier, 'JNE') || ')'
  );

  insert into public.notifications (user_id, type, title, body, reference_id)
  values (
    v_order.buyer_id, 'order_shipped',
    'Pesanan dikirim',
    'Pesanan ' || v_order.order_number || ' telah dikirim dengan resi ' || trim(p_tracking_number) || '.',
    v_order.id
  );
end;
$$;

-- 17. Per-order dispute resolution by Admin (no escrow/wallet, safe stock restoration)
drop function if exists public.admin_resolve_dispute(uuid, text, text);
create function public.admin_resolve_dispute(
  p_dispute_id uuid,
  p_decision text,
  p_note text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_dispute public.order_disputes%rowtype;
  v_order public.orders%rowtype;
  v_was_paid boolean := false;
  v_is_cancel boolean := false;
begin
  if not public.is_active_admin() then
    raise exception 'Hanya admin aktif yang dapat menyelesaikan sengketa';
  end if;

  if p_decision not in ('resolved_refund', 'resolved_release', 'resolved_cancelled', 'resolved_completed') then
    raise exception 'Keputusan tidak valid';
  end if;

  v_is_cancel := p_decision in ('resolved_refund', 'resolved_cancelled');

  select * into v_dispute from public.order_disputes where id = p_dispute_id for update;
  if v_dispute.id is null then raise exception 'Sengketa tidak ditemukan'; end if;
  if v_dispute.status not in ('open', 'under_review') then
    raise exception 'Sengketa sudah diselesaikan sebelumnya';
  end if;

  select * into v_order from public.orders where id = v_dispute.order_id for update;

  if v_is_cancel then
    select (
      v_order.paid_at is not null
      or exists (
        select 1 from public.payments p
        where p.order_id = v_order.id and p.status = 'verified'
      )
    ) into v_was_paid;
  end if;

  update public.order_disputes
  set status = p_decision,
      admin_decision = p_note,
      manual_refund_status = case when v_is_cancel and v_was_paid then 'pending' else 'none' end,
      resolved_by = v_uid,
      resolved_at = now(),
      updated_at = now()
  where id = v_dispute.id;

  if v_is_cancel then
    update public.orders
    set status = 'cancelled',
        cancellation_reason = 'Dibatalkan via sengketa: ' || p_note,
        updated_at = now()
    where id = v_order.id;

    -- Restore product availability only if item was never shipped;
    -- if already shipped/returned, hide listing so seller inspects condition first
    if v_order.product_id is not null then
      if v_order.shipped_at is null then
        update public.products
        set status = 'available', stock_quantity = 1, updated_at = now()
        where id = v_order.product_id;
      else
        update public.products
        set status = 'hidden', stock_quantity = 1, updated_at = now()
        where id = v_order.product_id;
      end if;
    end if;

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
    values (
      v_order.id, v_uid, 'admin', 'dispute_cancelled',
      'Sengketa diselesaikan (Transaksi Dibatalkan)',
      case
        when v_was_paid then p_note || ' — Menunggu bukti transfer pengembalian dana manual.'
        else p_note
      end
    );
  else
    update public.orders
    set status = 'completed',
        completed_at = now(),
        updated_at = now()
    where id = v_order.id;

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
    values (
      v_order.id, v_uid, 'admin', 'dispute_completed',
      'Sengketa diselesaikan (Transaksi Selesai)',
      p_note
    );
  end if;

  insert into public.admin_logs (admin_id, action, target_type, target_id, details)
  values (
    v_uid, 'resolve_dispute', 'order', v_order.id::text,
    jsonb_build_object(
      'decision', p_decision,
      'note', p_note,
      'dispute_id', v_dispute.id,
      'manual_refund_status', case when v_is_cancel and v_was_paid then 'pending' else 'none' end
    )
  );
end;
$$;

-- 18. Manual refund tracking columns & confirmation RPC (never assume DB cancel = money returned)
alter table public.order_disputes
  add column if not exists manual_refund_status text not null default 'none'
    check (manual_refund_status in ('none', 'pending', 'confirmed')),
  add column if not exists manual_refund_proof_path text,
  add column if not exists manual_refund_note text,
  add column if not exists manual_refund_confirmed_at timestamptz,
  add column if not exists manual_refund_confirmed_by uuid references public.profiles(id) on delete set null;

alter table public.order_disputes drop constraint if exists order_disputes_status_check;
alter table public.order_disputes add constraint order_disputes_status_check
  check (status in ('open', 'under_review', 'resolved_refund', 'resolved_release', 'resolved_cancelled', 'resolved_completed', 'rejected'));

create or replace function public.buyer_open_dispute(
  p_order_id uuid,
  p_category text,
  p_description text,
  p_evidence_paths jsonb default '[]'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order record;
  v_dispute record;
begin
  if v_uid is null then raise exception 'Belum terautentikasi.'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then raise exception 'Pesanan tidak ditemukan.'; end if;
  if v_order.buyer_id <> v_uid then raise exception 'Hanya pembeli yang dapat mengajukan komplain.'; end if;
  if v_order.status not in ('paid', 'processing', 'shipped', 'delivered') then
    raise exception 'Komplain hanya dapat diajukan pada pesanan aktif yang sudah dibayar.';
  end if;
  if trim(coalesce(p_category, '')) = '' or trim(coalesce(p_description, '')) = '' then
    raise exception 'Kategori masalah dan deskripsi wajib diisi.';
  end if;

  insert into public.order_disputes (
    order_id, buyer_id, seller_id, category, description, evidence_paths, status
  ) values (
    p_order_id, v_uid, v_order.seller_id, trim(p_category), trim(p_description),
    coalesce(p_evidence_paths, '[]'::jsonb), 'open'
  )
  returning * into v_dispute;

  update public.orders
  set status = 'disputed',
      disputed_at = now(),
      updated_at = now()
  where id = p_order_id;

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    p_order_id, v_uid, 'buyer', 'dispute_opened',
    'Sengketa Dibuka: ' || trim(p_category),
    trim(p_description)
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_order.seller_id, 'dispute_opened', 'Komplain Pesanan Dibuka',
    'Pembeli mengajukan komplain untuk ' || v_order.order_number || '. Transaksi ditahan dari penyelesaian otomatis hingga ditinjau.',
    'order', p_order_id::text
  );

  return to_jsonb(v_dispute);
end;
$$;

create or replace function public.record_manual_refund_confirmation(
  p_dispute_id uuid,
  p_proof_path text,
  p_note text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_is_admin boolean := public.is_active_admin();
  v_dispute public.order_disputes%rowtype;
  v_order public.orders%rowtype;
begin
  if v_uid is null then raise exception 'Unauthorized'; end if;

  select * into v_dispute from public.order_disputes where id = p_dispute_id for update;
  if v_dispute.id is null then raise exception 'Sengketa tidak ditemukan'; end if;

  if not (v_dispute.seller_id = v_uid or v_is_admin) then
    raise exception 'Hanya penjual terkait atau admin aktif yang dapat mencatat bukti pengembalian dana manual';
  end if;

  if v_dispute.status not in ('resolved_refund', 'resolved_cancelled') then
    raise exception 'Pengembalian dana manual hanya berlaku untuk sengketa yang dibatalkan';
  end if;

  if coalesce(trim(p_proof_path), '') = '' then
    raise exception 'Bukti transfer pengembalian dana wajib diunggah';
  end if;

  select * into v_order from public.orders where id = v_dispute.order_id;

  update public.order_disputes
  set manual_refund_status = 'confirmed',
      manual_refund_proof_path = trim(p_proof_path),
      manual_refund_note = nullif(trim(p_note), ''),
      manual_refund_confirmed_at = now(),
      manual_refund_confirmed_by = v_uid,
      updated_at = now()
  where id = v_dispute.id;

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    v_dispute.order_id,
    v_uid,
    case when v_is_admin then 'admin' else 'seller' end,
    'manual_refund_confirmed',
    'Bukti pengembalian dana manual dicatat',
    coalesce(nullif(trim(p_note), ''), 'Bukti transfer pengembalian dana manual telah diunggah.')
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_dispute.buyer_id,
    'manual_refund_confirmed',
    'Bukti pengembalian dana tersedia',
    'Bukti transfer pengembalian dana manual untuk pesanan ' || coalesce(v_order.order_number, '') || ' telah dicatat.',
    'order',
    v_dispute.order_id::text
  );

  if v_is_admin then
    insert into public.admin_logs (admin_id, action, target_type, target_id, details)
    values (
      v_uid, 'record_manual_refund', 'order', v_dispute.order_id::text,
      jsonb_build_object('dispute_id', v_dispute.id, 'proof_path', trim(p_proof_path), 'note', p_note)
    );
  end if;
end;
$$;

grant execute on function public.buyer_select_payment_method(uuid, uuid) to authenticated;
grant execute on function public.buyer_submit_payment_proof(uuid, uuid, text, integer, timestamptz, text) to authenticated;
grant execute on function public.seller_verify_payment(uuid, boolean, text) to authenticated;
grant execute on function public.buyer_cancel_pending_order(uuid, text) to authenticated;
grant execute on function public.buyer_open_dispute(uuid, text, text, jsonb) to authenticated;
grant execute on function public.record_manual_refund_confirmation(uuid, text, text) to authenticated;
grant execute on function public.expire_overdue_manual_payments() to service_role;
grant execute on function public.auto_complete_delivered_orders() to service_role;

revoke all on function public.buyer_confirm_delivery(uuid, text) from public, anon;
grant execute on function public.buyer_confirm_delivery(uuid, text) to authenticated;

revoke all on function public.seller_submit_shipment(uuid, text, text, text, text, text) from public, anon;
grant execute on function public.seller_submit_shipment(uuid, text, text, text, text, text) to authenticated;

revoke all on function public.admin_resolve_dispute(uuid, text, text) from public, anon;
grant execute on function public.admin_resolve_dispute(uuid, text, text) to authenticated;

commit;
