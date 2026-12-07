-- Migration: Full C2C Buyer-Seller Marketplace Flow for Loopin
-- Menambahkan dukungan: seller_profiles, carts, cart_items, payments, shipments,
-- shipment_evidence, delivery_confirmations, order_disputes, order_timeline,
-- conversations, messages, notifications, seller_wallets, wallet_transactions,
-- payout_requests, private bucket 'evidence', serta RPC transaksi atomik.

begin;

-- 1. Perluasan tabel existing (aman & backward-compatible)
alter table public.products
  add column if not exists brand text,
  add column if not exists stock_quantity integer not null default 1;

alter table public.products
  drop constraint if exists products_stock_quantity_check;
alter table public.products
  add constraint products_stock_quantity_check check (stock_quantity >= 0);

alter table public.orders
  add column if not exists checkout_group_id uuid,
  add column if not exists recipient_name text,
  add column if not exists recipient_phone text,
  add column if not exists courier text,
  add column if not exists shipping_cost integer not null default 0,
  add column if not exists service_fee integer not null default 0,
  add column if not exists discount_amount integer not null default 0,
  add column if not exists payment_expires_at timestamptz,
  add column if not exists paid_at timestamptz,
  add column if not exists shipped_at timestamptz,
  add column if not exists delivered_at timestamptz,
  add column if not exists inspection_deadline_at timestamptz,
  add column if not exists disputed_at timestamptz;

-- 2. Tabel Seller Profiles
create table if not exists public.seller_profiles (
  id uuid primary key references public.profiles(id) on delete cascade,
  store_name text not null,
  store_description text,
  store_avatar_url text,
  contact_phone text,
  origin_address text not null,
  origin_city text,
  payout_bank_name text,
  payout_account_number text,
  payout_account_holder text,
  is_active boolean not null default true,
  rating_avg numeric(3,2) not null default 0,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.seller_profiles enable row level security;

drop policy if exists "seller_profiles_select_public" on public.seller_profiles;
create policy "seller_profiles_select_public"
  on public.seller_profiles for select
  to anon, authenticated
  using (is_active = true or id = (select auth.uid()) or public.is_active_admin());

drop policy if exists "seller_profiles_upsert_own" on public.seller_profiles;
create policy "seller_profiles_upsert_own"
  on public.seller_profiles for insert
  to authenticated
  with check (id = (select auth.uid()));

drop policy if exists "seller_profiles_update_own" on public.seller_profiles;
create policy "seller_profiles_update_own"
  on public.seller_profiles for update
  to authenticated
  using (id = (select auth.uid()) or public.is_active_admin())
  with check (id = (select auth.uid()) or public.is_active_admin());

-- 3. Tabel Carts & Cart Items
create table if not exists public.carts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.cart_items (
  id uuid primary key default gen_random_uuid(),
  cart_id uuid not null references public.carts(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  quantity integer not null default 1 check (quantity = 1),
  created_at timestamptz not null default now(),
  unique(cart_id, product_id)
);

create index if not exists idx_cart_items_cart_id on public.cart_items(cart_id);
create index if not exists idx_cart_items_product_id on public.cart_items(product_id);

alter table public.carts enable row level security;
alter table public.cart_items enable row level security;

drop policy if exists "carts_own" on public.carts;
create policy "carts_own"
  on public.carts for all
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "cart_items_own" on public.cart_items;
create policy "cart_items_own"
  on public.cart_items for all
  to authenticated
  using (
    exists (
      select 1 from public.carts c
      where c.id = cart_id and c.user_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.carts c
      where c.id = cart_id and c.user_id = (select auth.uid())
    )
  );

-- 4. Tabel Payments (dengan idempotency & external_reference unik)
create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid references public.orders(id) on delete cascade,
  checkout_group_id uuid not null,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  provider text not null default 'manual_sandbox',
  external_reference text unique,
  idempotency_key text unique,
  amount integer not null check (amount >= 0),
  status text not null default 'pending' check (status in ('pending', 'paid', 'expired', 'failed', 'refunded')),
  payment_url text,
  raw_payload jsonb not null default '{}'::jsonb,
  expires_at timestamptz not null,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_payments_order_id on public.payments(order_id);
create index if not exists idx_payments_checkout_group on public.payments(checkout_group_id);
create index if not exists idx_payments_buyer_id on public.payments(buyer_id);

alter table public.payments enable row level security;

drop policy if exists "payments_select_participant_or_admin" on public.payments;
create policy "payments_select_participant_or_admin"
  on public.payments for select
  to authenticated
  using (
    buyer_id = (select auth.uid())
    or public.is_active_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_id and o.seller_id = (select auth.uid())
    )
  );

-- 5. Tabel Shipments & Shipment Evidence
create table if not exists public.shipments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete cascade,
  courier text not null,
  tracking_number text,
  status text not null default 'preparing' check (status in ('preparing', 'shipped', 'in_transit', 'delivered')),
  handover_at timestamptz,
  delivered_at timestamptz,
  tracking_history jsonb not null default '[]'::jsonb,
  pod_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.shipment_evidence (
  id uuid primary key default gen_random_uuid(),
  shipment_id uuid not null references public.shipments(id) on delete cascade,
  evidence_type text not null check (evidence_type in ('pre_pack_item', 'packed_package', 'shipping_label', 'courier_pod')),
  storage_path text not null,
  uploaded_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create index if not exists idx_shipments_order_id on public.shipments(order_id);
create index if not exists idx_shipment_evidence_shipment_id on public.shipment_evidence(shipment_id);

alter table public.shipments enable row level security;
alter table public.shipment_evidence enable row level security;

drop policy if exists "shipments_select_participant_or_admin" on public.shipments;
create policy "shipments_select_participant_or_admin"
  on public.shipments for select
  to authenticated
  using (
    public.is_active_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.buyer_id = (select auth.uid()) or o.seller_id = (select auth.uid()))
    )
  );

drop policy if exists "shipment_evidence_select_participant_or_admin" on public.shipment_evidence;
create policy "shipment_evidence_select_participant_or_admin"
  on public.shipment_evidence for select
  to authenticated
  using (
    public.is_active_admin()
    or exists (
      select 1 from public.shipments s
      join public.orders o on o.id = s.order_id
      where s.id = shipment_id
        and (o.buyer_id = (select auth.uid()) or o.seller_id = (select auth.uid()))
    )
  );

-- 6. Delivery Confirmations & Order Disputes & Order Timeline
create table if not exists public.delivery_confirmations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete cascade,
  confirmed_by uuid not null references public.profiles(id),
  condition_ok boolean not null default true,
  notes text,
  confirmed_at timestamptz not null default now()
);

create table if not exists public.order_disputes (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id),
  seller_id uuid not null references public.profiles(id),
  category text not null,
  description text not null,
  evidence_paths jsonb not null default '[]'::jsonb,
  status text not null default 'open' check (status in ('open', 'under_review', 'resolved_refund', 'resolved_release', 'rejected')),
  admin_decision text,
  resolved_by uuid references public.profiles(id),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.order_timeline (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  actor_id uuid references public.profiles(id),
  actor_role text not null,
  event_type text not null,
  title text not null,
  description text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_order_disputes_status on public.order_disputes(status);
create index if not exists idx_order_timeline_order_id on public.order_timeline(order_id, created_at);

alter table public.delivery_confirmations enable row level security;
alter table public.order_disputes enable row level security;
alter table public.order_timeline enable row level security;

drop policy if exists "delivery_confirmations_select_participant_or_admin" on public.delivery_confirmations;
create policy "delivery_confirmations_select_participant_or_admin"
  on public.delivery_confirmations for select
  to authenticated
  using (
    public.is_active_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.buyer_id = (select auth.uid()) or o.seller_id = (select auth.uid()))
    )
  );

drop policy if exists "order_disputes_select_participant_or_admin" on public.order_disputes;
create policy "order_disputes_select_participant_or_admin"
  on public.order_disputes for select
  to authenticated
  using (
    buyer_id = (select auth.uid())
    or seller_id = (select auth.uid())
    or public.is_active_admin()
  );

drop policy if exists "order_timeline_select_participant_or_admin" on public.order_timeline;
create policy "order_timeline_select_participant_or_admin"
  on public.order_timeline for select
  to authenticated
  using (
    public.is_active_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.buyer_id = (select auth.uid()) or o.seller_id = (select auth.uid()))
    )
  );

-- 7. Conversations, Messages & Notifications
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  seller_id uuid not null references public.profiles(id) on delete cascade,
  last_message_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique(product_id, buyer_id, seller_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (length(trim(body)) > 0),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  reference_type text,
  reference_id text,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_conversations_participants on public.conversations(buyer_id, seller_id, last_message_at desc);
create index if not exists idx_messages_conversation_id on public.messages(conversation_id, created_at);
create index if not exists idx_notifications_user_id on public.notifications(user_id, is_read, created_at desc);

alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;

drop policy if exists "conversations_participant_select" on public.conversations;
create policy "conversations_participant_select"
  on public.conversations for select
  to authenticated
  using (buyer_id = (select auth.uid()) or seller_id = (select auth.uid()));

drop policy if exists "conversations_buyer_insert" on public.conversations;
create policy "conversations_buyer_insert"
  on public.conversations for insert
  to authenticated
  with check (buyer_id = (select auth.uid()) and buyer_id <> seller_id);

drop policy if exists "messages_participant_select" on public.messages;
create policy "messages_participant_select"
  on public.messages for select
  to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.buyer_id = (select auth.uid()) or c.seller_id = (select auth.uid()))
    )
  );

drop policy if exists "messages_participant_insert" on public.messages;
create policy "messages_participant_insert"
  on public.messages for insert
  to authenticated
  with check (
    sender_id = (select auth.uid())
    and exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.buyer_id = (select auth.uid()) or c.seller_id = (select auth.uid()))
    )
  );

drop policy if exists "messages_participant_update_read" on public.messages;
create policy "messages_participant_update_read"
  on public.messages for update
  to authenticated
  using (
    sender_id <> (select auth.uid())
    and exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.buyer_id = (select auth.uid()) or c.seller_id = (select auth.uid()))
    )
  )
  with check (is_read = true);

drop policy if exists "notifications_own_select" on public.notifications;
create policy "notifications_own_select"
  on public.notifications for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "notifications_own_update" on public.notifications;
create policy "notifications_own_update"
  on public.notifications for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Trigger notifikasi pesan baru
create or replace function public.notify_on_new_message()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_conv record;
  v_recipient uuid;
  v_sender_name text;
begin
  select * into v_conv from public.conversations where id = new.conversation_id;
  if not found then
    return new;
  end if;

  v_recipient := case when new.sender_id = v_conv.buyer_id then v_conv.seller_id else v_conv.buyer_id end;
  select full_name into v_sender_name from public.profiles where id = new.sender_id;

  update public.conversations
  set last_message_at = now()
  where id = new.conversation_id;

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_recipient,
    'chat_message',
    'Pesan baru dari ' || coalesce(v_sender_name, 'Pengguna'),
    left(new.body, 120),
    'conversation',
    v_conv.id::text
  );

  return new;
end;
$$;

drop trigger if exists trg_notify_on_new_message on public.messages;
create trigger trg_notify_on_new_message
  after insert on public.messages
  for each row execute function public.notify_on_new_message();

-- 8. Seller Wallets, Wallet Transactions & Payout Requests
create table if not exists public.seller_wallets (
  seller_id uuid primary key references public.profiles(id) on delete cascade,
  pending_balance integer not null default 0 check (pending_balance >= 0),
  available_balance integer not null default 0 check (available_balance >= 0),
  total_earned integer not null default 0 check (total_earned >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete cascade,
  order_id uuid references public.orders(id),
  type text not null check (type in ('sale_pending', 'sale_released', 'service_fee', 'refund_reversal', 'payout')),
  amount integer not null,
  description text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.payout_requests (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete cascade,
  amount integer not null check (amount > 0),
  bank_name text not null,
  account_number text not null,
  account_holder text not null,
  status text not null default 'pending' check (status in ('pending', 'processing', 'completed', 'rejected')),
  admin_note text,
  processed_by uuid references public.profiles(id),
  processed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_wallet_tx_seller on public.wallet_transactions(seller_id, created_at desc);
create index if not exists idx_payout_requests_seller on public.payout_requests(seller_id, created_at desc);

alter table public.seller_wallets enable row level security;
alter table public.wallet_transactions enable row level security;
alter table public.payout_requests enable row level security;

drop policy if exists "seller_wallets_own_or_admin" on public.seller_wallets;
create policy "seller_wallets_own_or_admin"
  on public.seller_wallets for select
  to authenticated
  using (seller_id = (select auth.uid()) or public.is_active_admin());

drop policy if exists "wallet_tx_own_or_admin" on public.wallet_transactions;
create policy "wallet_tx_own_or_admin"
  on public.wallet_transactions for select
  to authenticated
  using (seller_id = (select auth.uid()) or public.is_active_admin());

drop policy if exists "payout_requests_own_or_admin" on public.payout_requests;
create policy "payout_requests_own_or_admin"
  on public.payout_requests for select
  to authenticated
  using (seller_id = (select auth.uid()) or public.is_active_admin());

-- 9. Private Storage Bucket 'evidence' untuk bukti pengiriman & komplain
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'evidence',
  'evidence',
  false,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

drop policy if exists "evidence_insert_own_order_folder" on storage.objects;
create policy "evidence_insert_own_order_folder"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'evidence'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "evidence_select_own_or_admin" on storage.objects;
create policy "evidence_select_own_or_admin"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'evidence'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_active_admin()
      or exists (
        select 1 from public.orders o
        where o.id::text = (storage.foldername(name))[2]
          and (o.buyer_id = (select auth.uid()) or o.seller_id = (select auth.uid()))
      )
    )
  );

-- 10. RPC Transaksi Atomik & Idempotent

-- A. Checkout Cart / Multi-Product (Sub-order per seller)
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
  v_buyer_id uuid;
  v_buyer_profile record;
  v_existing_payment record;
  v_group_id uuid := gen_random_uuid();
  v_expires_at timestamptz := now() + interval '24 hours';
  v_prod record;
  v_image_url text;
  v_order_number text;
  v_order_id uuid;
  v_shipping_cost integer := 15000;
  v_service_fee integer;
  v_total integer;
  v_grand_total integer := 0;
  v_created_orders jsonb := '[]'::jsonb;
  v_ext_ref text;
begin
  v_buyer_id := auth.uid();
  if v_buyer_id is null then
    raise exception 'Pengguna belum terautentikasi.';
  end if;

  select * into v_buyer_profile from public.profiles where id = v_buyer_id;
  if not found or v_buyer_profile.account_status <> 'active' then
    raise exception 'Akun Anda tidak aktif atau sedang ditangguhkan.';
  end if;
  if v_buyer_profile.role = 'admin' then
    raise exception 'Akun admin tidak diperkenankan melakukan pembelian.';
  end if;

  if p_product_ids is null or array_length(p_product_ids, 1) is null then
    raise exception 'Daftar produk checkout tidak boleh kosong.';
  end if;

  if trim(coalesce(p_recipient_name, '')) = '' or
     trim(coalesce(p_recipient_phone, '')) = '' or
     trim(coalesce(p_shipping_address, '')) = '' then
    raise exception 'Nama penerima, nomor telepon, dan alamat pengiriman wajib diisi.';
  end if;

  -- Idempotency check
  if p_idempotency_key is not null and trim(p_idempotency_key) <> '' then
    select * into v_existing_payment
    from public.payments
    where idempotency_key = p_idempotency_key and buyer_id = v_buyer_id;
    if found then
      return jsonb_build_object(
        'checkout_group_id', v_existing_payment.checkout_group_id,
        'external_reference', v_existing_payment.external_reference,
        'amount', v_existing_payment.amount,
        'expires_at', v_existing_payment.expires_at,
        'idempotent_replay', true
      );
    end if;
  end if;

  -- Kunci seluruh baris produk secara terurut untuk mencegah deadlock & double purchase
  for v_prod in
    select * from public.products
    where id = any(p_product_ids)
    order by id
    for update
  loop
    if v_prod.seller_id = v_buyer_id then
      raise exception 'Anda tidak dapat membeli produk jualan Anda sendiri (%).', v_prod.title;
    end if;
    if v_prod.moderation_status <> 'approved' then
      raise exception 'Produk "%" belum disetujui untuk transaksi.', v_prod.title;
    end if;
    if v_prod.status <> 'available' or v_prod.stock_quantity < 1 then
      raise exception 'Produk "%" sudah tidak tersedia atau terkunci dalam checkout lain.', v_prod.title;
    end if;
    if exists (
      select 1 from public.orders
      where product_id = v_prod.id
        and status in (
          'pending_payment', 'paid', 'processing', 'shipped', 'delivered',
          'pending_confirmation', 'confirmed', 'ready_for_pickup'
        )
    ) then
      raise exception 'Produk "%" sedang dalam transaksi aktif oleh pembeli lain.', v_prod.title;
    end if;

    select download_url into v_image_url
    from public.product_images
    where product_id = v_prod.id
    order by sort_order asc
    limit 1;

    v_service_fee := greatest(2000, round(v_prod.price * 0.02)::integer);
    v_total := v_prod.price + v_shipping_cost + v_service_fee;
    v_grand_total := v_grand_total + v_total;
    v_order_number := 'ORD-' || to_char(now(), 'YYYYMMDD') || '-' || upper(substring(md5(random()::text || v_prod.id::text) from 1 for 6));

    insert into public.orders (
      order_number, checkout_group_id, product_id, buyer_id, seller_id,
      product_title, product_price, product_image_url, quantity,
      subtotal, shipping_cost, service_fee, discount_amount, total_amount,
      payment_method, recipient_name, recipient_phone, shipping_address,
      courier, notes, status, payment_expires_at
    ) values (
      v_order_number, v_group_id, v_prod.id, v_buyer_id, v_prod.seller_id,
      v_prod.title, v_prod.price, v_image_url, 1,
      v_prod.price, v_shipping_cost, v_service_fee, 0, v_total,
      coalesce(nullif(trim(p_payment_method), ''), 'virtual_account'),
      trim(p_recipient_name), trim(p_recipient_phone), trim(p_shipping_address),
      coalesce(nullif(trim(p_courier), ''), 'JNE'),
      nullif(trim(p_notes), ''), 'pending_payment', v_expires_at
    )
    returning id into v_order_id;

    update public.products
    set status = 'sold', stock_quantity = 0, updated_at = now()
    where id = v_prod.id;

    insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
    values (
      v_order_id, v_buyer_id, 'buyer', 'order_created',
      'Pesanan Dibuat',
      'Menunggu pembayaran sebelum ' || to_char(v_expires_at at time zone 'Asia/Jakarta', 'DD Mon YYYY HH24:MI') || ' WIB'
    );

    v_created_orders := v_created_orders || jsonb_build_object(
      'order_id', v_order_id,
      'order_number', v_order_number,
      'seller_id', v_prod.seller_id,
      'total_amount', v_total
    );
  end loop;

  if jsonb_array_length(v_created_orders) = 0 then
    raise exception 'Tidak ada produk valid yang dapat di-checkout.';
  end if;

  v_ext_ref := 'PAY-' || to_char(now(), 'YYYYMMDDHH24MISS') || '-' || upper(substring(v_group_id::text from 1 for 6));

  insert into public.payments (
    order_id, checkout_group_id, buyer_id, provider, external_reference,
    idempotency_key, amount, status, expires_at
  ) values (
    case when jsonb_array_length(v_created_orders) = 1
      then (v_created_orders->0->>'order_id')::uuid
      else null
    end,
    v_group_id, v_buyer_id, 'loopin_gateway_adapter', v_ext_ref,
    nullif(trim(p_idempotency_key), ''), v_grand_total, 'pending', v_expires_at
  );

  -- Hapus item yang sudah di-checkout dari keranjang
  delete from public.cart_items ci
  using public.carts c
  where ci.cart_id = c.id
    and c.user_id = v_buyer_id
    and ci.product_id = any(p_product_ids);

  return jsonb_build_object(
    'checkout_group_id', v_group_id,
    'external_reference', v_ext_ref,
    'amount', v_grand_total,
    'expires_at', v_expires_at,
    'orders', v_created_orders
  );
end;
$$;

-- B. Verifikasi Pembayaran (Idempotent, dipanggil webhook server/Edge Function)
create or replace function public.process_payment_webhook(
  p_external_reference text,
  p_status text,
  p_payload jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_payment record;
  v_order record;
  v_net_amount integer;
begin
  select * into v_payment
  from public.payments
  where external_reference = p_external_reference
  for update;

  if not found then
    raise exception 'Referensi pembayaran tidak ditemukan: %', p_external_reference;
  end if;

  -- Idempotent guard: jangan proses ulang jika sudah final
  if v_payment.status in ('paid', 'expired', 'failed', 'refunded') then
    return jsonb_build_object(
      'status', v_payment.status,
      'already_processed', true,
      'external_reference', p_external_reference
    );
  end if;

  if p_status = 'paid' then
    update public.payments
    set status = 'paid',
        paid_at = now(),
        raw_payload = coalesce(p_payload, '{}'::jsonb),
        updated_at = now()
    where id = v_payment.id;

    for v_order in
      select * from public.orders
      where checkout_group_id = v_payment.checkout_group_id
        and status = 'pending_payment'
      for update
    loop
      update public.orders
      set status = 'paid',
          paid_at = now(),
          updated_at = now()
      where id = v_order.id;

      v_net_amount := greatest(0, v_order.subtotal);

      insert into public.seller_wallets (seller_id, pending_balance, available_balance, total_earned)
      values (v_order.seller_id, v_net_amount, 0, 0)
      on conflict (seller_id) do update
      set pending_balance = public.seller_wallets.pending_balance + v_net_amount,
          updated_at = now();

      insert into public.wallet_transactions (seller_id, order_id, type, amount, description)
      values (
        v_order.seller_id, v_order.id, 'sale_pending', v_net_amount,
        'Dana tertunda dari pesanan ' || v_order.order_number
      );

      insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
      values (
        v_order.id, v_order.buyer_id, 'system', 'payment_verified',
        'Pembayaran Terverifikasi',
        'Pembayaran berhasil diverifikasi. Menunggu penjual memproses pesanan.'
      );

      insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
      values
        (v_order.seller_id, 'order_paid', 'Pesanan Baru Dibayar!', 'Pesanan ' || v_order.order_number || ' siap diproses.', 'order', v_order.id::text),
        (v_order.buyer_id, 'payment_success', 'Pembayaran Berhasil', 'Pembayaran untuk ' || v_order.order_number || ' telah dikonfirmasi.', 'order', v_order.id::text);
    end loop;

    return jsonb_build_object('status', 'paid', 'already_processed', false);

  elsif p_status in ('expired', 'failed') then
    update public.payments
    set status = p_status,
        raw_payload = coalesce(p_payload, '{}'::jsonb),
        updated_at = now()
    where id = v_payment.id;

    for v_order in
      select * from public.orders
      where checkout_group_id = v_payment.checkout_group_id
        and status = 'pending_payment'
      for update
    loop
      update public.orders
      set status = 'cancelled',
          cancellation_reason = case when p_status = 'expired' then 'Batas waktu pembayaran habis' else 'Pembayaran gagal' end,
          updated_at = now()
      where id = v_order.id;

      update public.products
      set status = 'available',
          stock_quantity = 1,
          updated_at = now()
      where id = v_order.product_id;

      insert into public.order_timeline (order_id, actor_role, event_type, title, description)
      values (
        v_order.id, 'system', 'payment_' || p_status,
        'Pesanan Dibatalkan',
        case when p_status = 'expired' then 'Batas waktu pembayaran kedaluwarsa. Stok produk dilepas.' else 'Pembayaran gagal.' end
      );
    end loop;

    return jsonb_build_object('status', p_status, 'already_processed', false);
  else
    raise exception 'Status webhook tidak dikenal: %', p_status;
  end if;
end;
$$;

-- C. Penjual memproses pesanan (paid -> processing)
create or replace function public.seller_process_order(p_order_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order record;
begin
  if v_uid is null then raise exception 'Belum terautentikasi.'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then raise exception 'Pesanan tidak ditemukan.'; end if;
  if v_order.seller_id <> v_uid then raise exception 'Hanya penjual yang berhak memproses pesanan ini.'; end if;
  if v_order.status <> 'paid' then raise exception 'Pesanan hanya bisa diproses setelah dibayar.'; end if;

  update public.orders
  set status = 'processing', confirmed_at = now(), updated_at = now()
  where id = p_order_id
  returning * into v_order;

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (p_order_id, v_uid, 'seller', 'order_processing', 'Sedang Diproses Penjual', 'Penjual sedang menyiapkan dan mengemas barang.');

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (v_order.buyer_id, 'order_processing', 'Pesanan Diproses', 'Penjual sedang menyiapkan pesanan ' || v_order.order_number || '.', 'order', p_order_id::text);

  return to_jsonb(v_order);
end;
$$;

-- D. Penjual mengirim barang + wajib 3 foto bukti pengemasan & nomor resi (processing -> shipped)
create or replace function public.seller_submit_shipment(
  p_order_id uuid,
  p_courier text,
  p_tracking_number text,
  p_pre_pack_path text,
  p_packed_path text,
  p_label_path text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order record;
  v_shipment_id uuid;
begin
  if v_uid is null then raise exception 'Belum terautentikasi.'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then raise exception 'Pesanan tidak ditemukan.'; end if;
  if v_order.seller_id <> v_uid then raise exception 'Hanya penjual yang dapat mengunggah bukti pengiriman.'; end if;
  if v_order.status not in ('paid', 'processing') then
    raise exception 'Status pesanan tidak valid untuk pengiriman (%).', v_order.status;
  end if;

  if trim(coalesce(p_courier, '')) = '' or trim(coalesce(p_tracking_number, '')) = '' then
    raise exception 'Ekspedisi dan nomor resi wajib diisi.';
  end if;
  if trim(coalesce(p_pre_pack_path, '')) = '' or
     trim(coalesce(p_packed_path, '')) = '' or
     trim(coalesce(p_label_path, '')) = '' then
    raise exception 'Wajib mengunggah foto barang sebelum dikemas, foto paket, dan foto label pengiriman.';
  end if;

  insert into public.shipments (order_id, courier, tracking_number, status, handover_at, tracking_history)
  values (
    p_order_id, trim(p_courier), trim(p_tracking_number), 'shipped', now(),
    jsonb_build_array(
      jsonb_build_object(
        'status', 'shipped',
        'note', 'Paket diserahkan ke ' || trim(p_courier) || ' (Resi: ' || trim(p_tracking_number) || ')',
        'timestamp', now()
      )
    )
  )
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
      courier = trim(p_courier),
      shipped_at = now(),
      updated_at = now()
  where id = p_order_id
  returning * into v_order;

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    p_order_id, v_uid, 'seller', 'order_shipped',
    'Pesanan Dikirim',
    'Dikirim via ' || trim(p_courier) || ' dengan nomor resi ' || trim(p_tracking_number)
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_order.buyer_id, 'order_shipped', 'Pesanan Dikirim!',
    'Pesanan ' || v_order.order_number || ' telah dikirim via ' || trim(p_courier) || ' (' || trim(p_tracking_number) || ').',
    'order', p_order_id::text
  );

  return to_jsonb(v_order);
end;
$$;

-- E. Pembaruan tracking / konfirmasi tiba oleh kurir (shipped -> delivered)
create or replace function public.mark_order_delivered(
  p_order_id uuid,
  p_note text default 'Paket telah diterima di alamat tujuan',
  p_pod_path text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order record;
  v_shipment record;
  v_deadline timestamptz := now() + interval '2 days';
begin
  if v_uid is null then raise exception 'Belum terautentikasi.'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then raise exception 'Pesanan tidak ditemukan.'; end if;

  if not (v_order.seller_id = v_uid or v_order.buyer_id = v_uid or public.is_active_admin()) then
    raise exception 'Tidak memiliki akses ke pesanan ini.';
  end if;
  if v_order.status <> 'shipped' then
    raise exception 'Hanya pesanan berstatus Dikirim yang dapat ditandai Tiba.';
  end if;

  select * into v_shipment from public.shipments where order_id = p_order_id for update;
  if found then
    update public.shipments
    set status = 'delivered',
        delivered_at = now(),
        pod_url = coalesce(nullif(trim(p_pod_path), ''), pod_url),
        tracking_history = tracking_history || jsonb_build_array(
          jsonb_build_object('status', 'delivered', 'note', coalesce(p_note, 'Paket tiba'), 'timestamp', now())
        ),
        updated_at = now()
    where id = v_shipment.id;

    if p_pod_path is not null and trim(p_pod_path) <> '' then
      insert into public.shipment_evidence (shipment_id, evidence_type, storage_path, uploaded_by)
      values (v_shipment.id, 'courier_pod', trim(p_pod_path), v_uid);
    end if;
  end if;

  update public.orders
  set status = 'delivered',
      delivered_at = now(),
      inspection_deadline_at = v_deadline,
      updated_at = now()
  where id = p_order_id
  returning * into v_order;

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    p_order_id, v_uid, 'system', 'order_delivered',
    'Paket Telah Tiba',
    'Silakan periksa barang dan konfirmasi penerimaan sebelum ' || to_char(v_deadline at time zone 'Asia/Jakarta', 'DD Mon YYYY HH24:MI') || ' WIB.'
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_order.buyer_id, 'order_delivered', 'Paket Telah Tiba!',
    'Silakan periksa barang pesanan ' || v_order.order_number || ' dan konfirmasi penerimaan.',
    'order', p_order_id::text
  );

  return to_jsonb(v_order);
end;
$$;

-- F. Pembeli konfirmasi penerimaan -> completed + rilis dana ke available_balance
create or replace function public.buyer_confirm_delivery(
  p_order_id uuid,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order record;
  v_net_amount integer;
begin
  if v_uid is null then raise exception 'Belum terautentikasi.'; end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then raise exception 'Pesanan tidak ditemukan.'; end if;
  if v_order.buyer_id <> v_uid then raise exception 'Hanya pembeli yang dapat mengonfirmasi penerimaan.'; end if;
  if v_order.status not in ('shipped', 'delivered') then
    raise exception 'Pesanan tidak dalam status dikirim/tiba.';
  end if;
  if exists (
    select 1 from public.order_disputes
    where order_id = p_order_id and status in ('open', 'under_review')
  ) then
    raise exception 'Tidak dapat menyelesaikan pesanan saat sengketa masih aktif.';
  end if;

  insert into public.delivery_confirmations (order_id, confirmed_by, condition_ok, notes)
  values (p_order_id, v_uid, true, nullif(trim(p_notes), ''))
  on conflict (order_id) do nothing;

  update public.orders
  set status = 'completed',
      delivered_at = coalesce(delivered_at, now()),
      completed_at = now(),
      updated_at = now()
  where id = p_order_id
  returning * into v_order;

  v_net_amount := greatest(0, v_order.subtotal);

  update public.seller_wallets
  set pending_balance = greatest(0, pending_balance - v_net_amount),
      available_balance = available_balance + v_net_amount,
      total_earned = total_earned + v_net_amount,
      updated_at = now()
  where seller_id = v_order.seller_id;

  insert into public.wallet_transactions (seller_id, order_id, type, amount, description)
  values (
    v_order.seller_id, p_order_id, 'sale_released', v_net_amount,
    'Dana tersedia dari penyelesaian pesanan ' || v_order.order_number
  );

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (p_order_id, v_uid, 'buyer', 'order_completed', 'Pesanan Selesai', 'Pembeli mengonfirmasi barang diterima dengan baik. Dana diteruskan ke penjual.');

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_order.seller_id, 'order_completed', 'Pesanan Selesai & Dana Tersedia',
    'Pembeli mengonfirmasi pesanan ' || v_order.order_number || '. Saldo tersedia bertambah.',
    'order', p_order_id::text
  );

  return to_jsonb(v_order);
end;
$$;

-- G. Pembeli mengajukan sengketa/komplain (menahan auto-complete & payout)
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
    'Pembeli mengajukan komplain untuk ' || v_order.order_number || '. Dana ditahan hingga selesai ditinjau.',
    'order', p_order_id::text
  );

  return to_jsonb(v_dispute);
end;
$$;

-- H. Admin menyelesaikan sengketa (resolved_refund atau resolved_release)
create or replace function public.admin_resolve_dispute(
  p_dispute_id uuid,
  p_decision text,
  p_note text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_admin_id uuid := auth.uid();
  v_dispute record;
  v_order record;
  v_net_amount integer;
begin
  if not public.is_active_admin() then
    raise exception 'Hanya admin aktif yang dapat menyelesaikan sengketa.';
  end if;
  if p_decision not in ('resolved_refund', 'resolved_release') then
    raise exception 'Keputusan sengketa tidak valid.';
  end if;
  if trim(coalesce(p_note, '')) = '' then
    raise exception 'Catatan keputusan admin wajib diisi.';
  end if;

  select * into v_dispute from public.order_disputes where id = p_dispute_id for update;
  if not found then raise exception 'Data sengketa tidak ditemukan.'; end if;
  if v_dispute.status not in ('open', 'under_review') then
    raise exception 'Sengketa ini sudah diselesaikan.';
  end if;

  select * into v_order from public.orders where id = v_dispute.order_id for update;
  v_net_amount := greatest(0, v_order.subtotal);

  update public.order_disputes
  set status = p_decision,
      admin_decision = trim(p_note),
      resolved_by = v_admin_id,
      resolved_at = now(),
      updated_at = now()
  where id = p_dispute_id
  returning * into v_dispute;

  if p_decision = 'resolved_refund' then
    update public.orders
    set status = 'cancelled',
        cancellation_reason = 'Refund disetujui admin: ' || trim(p_note),
        updated_at = now()
    where id = v_order.id;

    update public.payments
    set status = 'refunded', updated_at = now()
    where checkout_group_id = v_order.checkout_group_id;

    update public.seller_wallets
    set pending_balance = greatest(0, pending_balance - v_net_amount),
        updated_at = now()
    where seller_id = v_order.seller_id;

    insert into public.wallet_transactions (seller_id, order_id, type, amount, description)
    values (
      v_order.seller_id, v_order.id, 'refund_reversal', -v_net_amount,
      'Pengembalian dana (refund) pesanan ' || v_order.order_number
    );
  else
    update public.orders
    set status = 'completed',
        completed_at = now(),
        updated_at = now()
    where id = v_order.id;

    update public.seller_wallets
    set pending_balance = greatest(0, pending_balance - v_net_amount),
        available_balance = available_balance + v_net_amount,
        total_earned = total_earned + v_net_amount,
        updated_at = now()
    where seller_id = v_order.seller_id;

    insert into public.wallet_transactions (seller_id, order_id, type, amount, description)
    values (
      v_order.seller_id, v_order.id, 'sale_released', v_net_amount,
      'Dana dirilis oleh admin setelah sengketa pesanan ' || v_order.order_number
    );
  end if;

  insert into public.order_timeline (order_id, actor_id, actor_role, event_type, title, description)
  values (
    v_order.id, v_admin_id, 'admin', 'dispute_resolved',
    case when p_decision = 'resolved_refund' then 'Sengketa Diputuskan: Refund ke Pembeli' else 'Sengketa Diputuskan: Dana Dirilis ke Penjual' end,
    trim(p_note)
  );

  insert into public.admin_logs (admin_id, action, target_type, target_id, details)
  values (
    v_admin_id, 'resolve_dispute', 'order', v_order.id::text,
    jsonb_build_object('dispute_id', p_dispute_id, 'decision', p_decision, 'note', trim(p_note))
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values
    (v_order.buyer_id, 'dispute_resolved', 'Keputusan Sengketa Admin', trim(p_note), 'order', v_order.id::text),
    (v_order.seller_id, 'dispute_resolved', 'Keputusan Sengketa Admin', trim(p_note), 'order', v_order.id::text);

  return to_jsonb(v_dispute);
end;
$$;

-- I. Pencairan Dana Penjual (Seller Payout Request & Admin Processing)
create or replace function public.request_seller_payout(p_amount integer)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_wallet record;
  v_seller record;
  v_payout record;
begin
  if v_uid is null then raise exception 'Belum terautentikasi.'; end if;
  if p_amount is null or p_amount < 10000 then
    raise exception 'Minimal penarikan dana adalah Rp 10.000.';
  end if;

  select * into v_seller from public.seller_profiles where id = v_uid;
  if not found or
     trim(coalesce(v_seller.payout_bank_name, '')) = '' or
     trim(coalesce(v_seller.payout_account_number, '')) = '' or
     trim(coalesce(v_seller.payout_account_holder, '')) = '' then
    raise exception 'Lengkapi data rekening pencairan dana pada Profil Toko terlebih dahulu.';
  end if;

  select * into v_wallet from public.seller_wallets where seller_id = v_uid for update;
  if not found or v_wallet.available_balance < p_amount then
    raise exception 'Saldo tersedia tidak mencukupi.';
  end if;

  update public.seller_wallets
  set available_balance = available_balance - p_amount,
      updated_at = now()
  where seller_id = v_uid;

  insert into public.payout_requests (
    seller_id, amount, bank_name, account_number, account_holder, status
  ) values (
    v_uid, p_amount, v_seller.payout_bank_name, v_seller.payout_account_number, v_seller.payout_account_holder, 'pending'
  )
  returning * into v_payout;

  insert into public.wallet_transactions (seller_id, type, amount, description)
  values (v_uid, 'payout', -p_amount, 'Permintaan pencairan dana ke ' || v_seller.payout_bank_name);

  return to_jsonb(v_payout);
end;
$$;

create or replace function public.admin_process_payout(
  p_payout_id uuid,
  p_new_status text,
  p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_admin_id uuid := auth.uid();
  v_payout record;
begin
  if not public.is_active_admin() then
    raise exception 'Hanya admin aktif yang dapat memproses pencairan dana.';
  end if;
  if p_new_status not in ('processing', 'completed', 'rejected') then
    raise exception 'Status payout tidak valid.';
  end if;

  select * into v_payout from public.payout_requests where id = p_payout_id for update;
  if not found then raise exception 'Permintaan payout tidak ditemukan.'; end if;
  if v_payout.status in ('completed', 'rejected') then
    raise exception 'Permintaan payout ini sudah final.';
  end if;

  update public.payout_requests
  set status = p_new_status,
      admin_note = nullif(trim(p_note), ''),
      processed_by = v_admin_id,
      processed_at = now(),
      updated_at = now()
  where id = p_payout_id
  returning * into v_payout;

  if p_new_status = 'rejected' then
    update public.seller_wallets
    set available_balance = available_balance + v_payout.amount,
        updated_at = now()
    where seller_id = v_payout.seller_id;

    insert into public.wallet_transactions (seller_id, type, amount, description)
    values (v_payout.seller_id, 'payout', v_payout.amount, 'Pengembalian saldo karena payout ditolak: ' || coalesce(p_note, '-'));
  end if;

  insert into public.admin_logs (admin_id, action, target_type, target_id, details)
  values (
    v_admin_id, 'process_payout', 'payout', p_payout_id::text,
    jsonb_build_object('status', p_new_status, 'amount', v_payout.amount, 'note', p_note)
  );

  insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
  values (
    v_payout.seller_id, 'payout_update', 'Status Pencairan Dana: ' || upper(p_new_status),
    coalesce(p_note, 'Permintaan pencairan dana Anda telah diperbarui.'),
    'payout', p_payout_id::text
  );

  return to_jsonb(v_payout);
end;
$$;

-- J. Grant & Revoke permissions RPC baru
revoke all on function public.checkout_cart_or_items(uuid[], text, text, text, text, text, text, text) from public, anon;
grant execute on function public.checkout_cart_or_items(uuid[], text, text, text, text, text, text, text) to authenticated;

revoke all on function public.process_payment_webhook(text, text, jsonb) from public, anon, authenticated;
grant execute on function public.process_payment_webhook(text, text, jsonb) to service_role;

revoke all on function public.seller_process_order(uuid) from public, anon;
grant execute on function public.seller_process_order(uuid) to authenticated;

revoke all on function public.seller_submit_shipment(uuid, text, text, text, text, text) from public, anon;
grant execute on function public.seller_submit_shipment(uuid, text, text, text, text, text) to authenticated;

revoke all on function public.mark_order_delivered(uuid, text, text) from public, anon;
grant execute on function public.mark_order_delivered(uuid, text, text) to authenticated;

revoke all on function public.buyer_confirm_delivery(uuid, text) from public, anon;
grant execute on function public.buyer_confirm_delivery(uuid, text) to authenticated;

revoke all on function public.buyer_open_dispute(uuid, text, text, jsonb) from public, anon;
grant execute on function public.buyer_open_dispute(uuid, text, text, jsonb) to authenticated;

revoke all on function public.admin_resolve_dispute(uuid, text, text) from public, anon;
grant execute on function public.admin_resolve_dispute(uuid, text, text) to authenticated;

revoke all on function public.request_seller_payout(integer) from public, anon;
grant execute on function public.request_seller_payout(integer) to authenticated;

revoke all on function public.admin_process_payout(uuid, text, text) from public, anon;
grant execute on function public.admin_process_payout(uuid, text, text) to authenticated;

commit;
