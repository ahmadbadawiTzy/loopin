-- Repair deployed manual-payment RPCs while retaining their signatures and ACLs.
begin;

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
  v_key text := nullif(trim(p_idempotency_key), '');
  v_requested_count integer;
begin
  if v_buyer_id is null then
    raise exception 'Unauthorized';
  end if;

  if not exists (
    select 1 from public.profiles where id = v_buyer_id
      and account_status = 'active' and role <> 'admin'
  ) then
    raise exception 'Akun tidak dapat melakukan pembelian';
  end if;

  if p_product_ids is null or cardinality(p_product_ids) = 0
      or array_position(p_product_ids, null::uuid) is not null then
    raise exception 'Daftar produk checkout tidak boleh kosong';
  end if;

  if coalesce(trim(p_recipient_name), '') = ''
      or coalesce(trim(p_recipient_phone), '') = ''
      or coalesce(trim(p_shipping_address), '') = '' then
    raise exception 'Nama penerima, nomor telepon, dan alamat wajib diisi';
  end if;

  select count(distinct product_id) into v_requested_count
  from unnest(p_product_ids) as requested(product_id);

  if v_key is not null then
    perform pg_advisory_xact_lock(hashtextextended(v_buyer_id::text || ':' || v_key, 0));
    select checkout_group_id, expires_at into v_existing_group, v_expires_at
    from public.payments
    where buyer_id = v_buyer_id
      and left(idempotency_key, -37) in (v_key, v_buyer_id::text || ':' || v_key)
    order by created_at, id
    limit 1;

    if not found then
      v_expires_at := now() + interval '24 hours';
    end if;

    if v_existing_group is not null then
      select array_agg(id order by product_id), coalesce(sum(total_amount), 0)
      into v_order_ids, v_total_all
      from public.orders
      where checkout_group_id = v_existing_group and buyer_id = v_buyer_id;

      if (
        select count(*) from public.orders
        where id = any(v_order_ids) and product_id = any(p_product_ids)
      ) <> cardinality(v_order_ids) or cardinality(v_order_ids) <> v_requested_count then
        raise exception 'Kunci checkout sudah dipakai untuk daftar produk lain';
      end if;

      select array_agg(p.external_reference order by o.product_id)
      into v_payment_refs
      from public.payments p
      join public.orders o on o.id = p.order_id
      where p.checkout_group_id = v_existing_group and p.buyer_id = v_buyer_id;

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

    if exists (
      select 1 from public.orders
      where product_id = v_prod.id and status in (
        'waiting_payment', 'waiting_confirmation', 'processing', 'shipped', 'disputed',
        'pending_payment', 'payment_verification', 'payment_rejected', 'paid',
        'delivered', 'pending_confirmation', 'confirmed', 'ready_for_pickup', 'refund_pending'
      )
    ) then
      raise exception 'Produk "%" sedang dalam transaksi aktif.', v_prod.title;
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
      when v_key is not null
      then v_buyer_id::text || ':' || v_key || ':' || v_prod.id::text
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

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
    values (
      v_order_id, v_buyer_id, 'buyer', 'waiting_payment',
      'Pesanan dibuat',
      'Silakan transfer sesuai metode pembayaran penjual dan unggah bukti pembayaran.'
    );

    v_order_ids := array_append(v_order_ids, v_order_id);
    v_payment_refs := array_append(v_payment_refs, v_ext_ref);
  end loop;

  if cardinality(v_order_ids) <> v_requested_count then
    raise exception 'Salah satu produk checkout tidak ditemukan';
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
  if v_order.buyer_id is distinct from v_uid then raise exception 'Forbidden'; end if;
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
  if v_order.buyer_id is distinct from v_uid then raise exception 'Forbidden'; end if;

  if v_order.status not in ('waiting_payment', 'pending_payment', 'payment_rejected') then
    raise exception 'Bukti pembayaran tidak dapat diunggah pada status %', v_order.status;
  end if;

  if v_order.payment_expires_at is not null and v_order.payment_expires_at < now() then
    raise exception 'Batas waktu pembayaran telah berakhir.';
  end if;

  if not exists (
    select 1 from storage.objects
    where bucket_id = 'payment-proofs' and name = trim(p_proof_image_path)
      and storage.foldername(name) = array[v_uid::text, v_order.id::text]
  ) then
    raise exception 'Foto bukti pembayaran wajib diunggah untuk pesanan ini';
  end if;

  if p_paid_amount is null or p_paid_amount <> v_order.total_amount then
    raise exception 'Nominal pembayaran harus sesuai dengan total tagihan (%)', v_order.total_amount;
  end if;

  select * into v_payment from public.payments where order_id = v_order.id order by created_at desc limit 1 for update;
  if v_payment.id is null then
    raise exception 'Data pembayaran pesanan tidak ditemukan';
  end if;

  if p_payment_method_id is not null and (
    p_payment_method_id is distinct from v_order.payment_method_id
    or v_order.payment_method_snapshot is null
  ) then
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

  if v_snapshot is null then
    raise exception 'Metode pembayaran belum dipilih';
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

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    v_order.id, v_uid, 'buyer', 'waiting_confirmation',
    'Bukti pembayaran diunggah',
    'Menunggu penjual memeriksa mutasi dan mengonfirmasi pembayaran.'
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_order.seller_id, 'waiting_confirmation',
    'Bukti pembayaran masuk',
    'Pembeli mengunggah bukti pembayaran untuk pesanan ' || v_order.order_number || '. Periksa mutasi Anda lalu konfirmasi.',
    'order', v_order.id::text
  );

  return v_proof_id;
end;
$$;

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

  if p_approved is null then raise exception 'Keputusan verifikasi wajib diisi'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.id is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_order.seller_id is distinct from v_uid then raise exception 'Forbidden'; end if;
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

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
    values (
      v_order.id, v_uid, 'seller', 'processing',
      'Pembayaran dikonfirmasi penjual',
      'Penjual telah mengonfirmasi pembayaran masuk dan sedang menyiapkan pengiriman.'
    );

    insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
    values (
      v_order.buyer_id, 'payment_verified',
      'Pembayaran dikonfirmasi',
      'Pembayaran untuk pesanan ' || v_order.order_number || ' telah dikonfirmasi penjual dan sedang diproses.',
      'order', v_order.id::text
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

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
    values (
      v_order.id, v_uid, 'seller', 'waiting_payment',
      'Bukti pembayaran ditolak',
      trim(p_reason)
    );

    insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
    values (
      v_order.buyer_id, 'payment_rejected',
      'Bukti pembayaran ditolak',
      'Bukti pembayaran pesanan ' || v_order.order_number || ' ditolak: ' || trim(p_reason) || '. Silakan unggah ulang.',
      'order', v_order.id::text
    );
  end if;
end;
$$;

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
  if v_order.buyer_id is distinct from v_uid then raise exception 'Forbidden'; end if;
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

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    v_order.id, v_uid, 'buyer', 'cancelled',
    'Pesanan dibatalkan',
    coalesce(nullif(trim(p_reason), ''), 'Dibatalkan oleh pembeli sebelum pembayaran terkonfirmasi.')
  );
end;
$$;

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

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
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

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
    values (
      v_order.id, null, 'system', 'completed',
      'Pesanan selesai otomatis',
      'Batas waktu konfirmasi penerimaan berakhir tanpa sengketa.'
    );

    insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
    values (
      v_order.seller_id, 'order_completed',
      'Pesanan selesai otomatis',
      'Pesanan ' || v_order.order_number || ' otomatis diselesaikan sistem.',
      'order', v_order.id::text
    );

    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

create or replace function public.buyer_confirm_delivery(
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
  if v_order.buyer_id is distinct from v_uid then raise exception 'Forbidden'; end if;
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

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    v_order.id, v_uid, 'buyer', 'completed',
    'Transaksi selesai',
    'Pembeli mengonfirmasi barang diterima dengan baik.'
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_order.seller_id, 'order_completed',
    'Transaksi selesai',
    'Pembeli mengonfirmasi pesanan ' || v_order.order_number || ' telah diterima.',
    'order', v_order.id::text
  );
end;
$$;

create or replace function public.seller_submit_shipment(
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
  if v_order.seller_id is distinct from v_uid then raise exception 'Forbidden'; end if;
  if v_order.status not in ('processing', 'paid') then
    raise exception 'Pesanan belum siap dikirim (status saat ini: %)', v_order.status;
  end if;

  if length(coalesce(trim(p_tracking_number), '')) < 5 then
    raise exception 'Nomor resi pengiriman wajib diisi';
  end if;

  if coalesce(trim(p_pre_pack_path), '') = '' or coalesce(trim(p_packed_path), '') = '' or coalesce(trim(p_label_path), '') = '' then
    raise exception 'Ketiga foto bukti pengiriman wajib diunggah';
  end if;

  if (
    select count(*) from storage.objects
    where bucket_id = 'evidence'
      and name in (trim(p_pre_pack_path), trim(p_packed_path), trim(p_label_path))
      and storage.foldername(name) = array[v_uid::text, v_order.id::text]
  ) <> 3 then
    raise exception 'Unggah tiga foto bukti berbeda untuk pesanan ini';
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

  insert into public.shipment_evidence (shipment_id, evidence_type, storage_path, uploaded_by)
  values
    (v_shipment_id, 'pre_pack_item', trim(p_pre_pack_path), v_uid),
    (v_shipment_id, 'packed_package', trim(p_packed_path), v_uid),
    (v_shipment_id, 'shipping_label', trim(p_label_path), v_uid);

  update public.orders
  set status = 'shipped',
      courier = coalesce(nullif(trim(p_courier), ''), v_order.courier, 'JNE'),
      shipped_at = now(),
      updated_at = now()
  where id = v_order.id;

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    v_order.id, v_uid, 'seller', 'shipped',
    'Barang dikirim',
    'Resi ' || trim(p_tracking_number) || ' (' || coalesce(nullif(trim(p_courier), ''), v_order.courier, 'JNE') || ')'
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_order.buyer_id, 'order_shipped',
    'Pesanan dikirim',
    'Pesanan ' || v_order.order_number || ' telah dikirim dengan resi ' || trim(p_tracking_number) || '.',
    'order', v_order.id::text
  );
end;
$$;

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
  if v_order.buyer_id is distinct from v_uid then raise exception 'Hanya pembeli yang dapat mengajukan komplain.'; end if;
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

revoke execute on function public.expire_overdue_manual_payments() from public, anon, authenticated;
revoke execute on function public.auto_complete_delivered_orders() from public, anon, authenticated;
grant execute on function public.expire_overdue_manual_payments() to service_role;
grant execute on function public.auto_complete_delivered_orders() to service_role;

revoke update on public.messages from public, anon, authenticated;
grant update (is_read) on public.messages to authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
      and not exists (
        select 1 from pg_publication_tables
        where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
      ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end;
$$;

commit;
