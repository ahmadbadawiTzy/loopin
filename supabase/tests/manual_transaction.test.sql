\set ON_ERROR_STOP on
begin;

-- Designed for the disposable marketplace fixture, never run against a hosted project.
insert into public.profiles (id, role, account_status) values
  ('00000000-0000-0000-0000-000000000001', 'user', 'active'),
  ('00000000-0000-0000-0000-000000000002', 'user', 'active'),
  ('00000000-0000-0000-0000-000000000003', 'user', 'active'),
  ('00000000-0000-0000-0000-000000000004', 'admin', 'active');
insert into public.products (id, seller_id, title, price) values
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', 'Produk uji A', 50000),
  ('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003', 'Produk uji B', 60000);
insert into public.seller_payment_methods (seller_id, method_type, method_name, bank_name, account_number, account_holder) values
  ('00000000-0000-0000-0000-000000000002', 'bank_transfer', 'Transfer uji A', 'Bank A', '12345', 'Penjual A'),
  ('00000000-0000-0000-0000-000000000003', 'bank_transfer', 'Transfer uji B', 'Bank B', '67890', 'Penjual B');

do $test$
declare
  buyer constant uuid := '00000000-0000-0000-0000-000000000001';
  seller constant uuid := '00000000-0000-0000-0000-000000000002';
  other_seller constant uuid := '00000000-0000-0000-0000-000000000003';
  admin constant uuid := '00000000-0000-0000-0000-000000000004';
  first_product constant uuid := '10000000-0000-0000-0000-000000000001';
  second_product constant uuid := '10000000-0000-0000-0000-000000000002';
  first_order uuid;
  second_order uuid;
  result jsonb;
  replay jsonb;
  proof text;
  saved_method_id uuid;
  shipment_prefix text;
  dispute_id uuid;
begin
  perform set_config('request.jwt.claim.sub', buyer::text, true);
  set local role authenticated;

  result := public.checkout_cart_or_items(array[first_product, second_product],
    'Pembeli', '08123456789', 'Alamat sintetis', 'JNE', 'bank_transfer', null, 'run-key');
  replay := public.checkout_cart_or_items(array[first_product, second_product],
    'Pembeli', '08123456789', 'Alamat sintetis', 'JNE', 'bank_transfer', null, 'run-key');
  if jsonb_array_length(result->'order_ids') <> 2
      or result->'checkout_group_id' is distinct from replay->'checkout_group_id'
      or result->'expires_at' is distinct from replay->'expires_at'
      or result->'external_reference' is distinct from replay->'external_reference'
      or result->'payment_references' is distinct from replay->'payment_references' then
    raise exception 'Checkout/replay gagal';
  end if;

  begin
    perform public.checkout_cart_or_items(array[first_product],
      'Pembeli', '08123456789', 'Alamat sintetis', 'JNE', 'bank_transfer', null, 'run');
    raise exception 'Checkout ganda diterima';
  exception when raise_exception then
    if sqlerrm not like '%tidak tersedia%' then raise; end if;
  end;

  reset role;
  select id into strict first_order from public.orders where product_id = first_product;
  select id into strict second_order from public.orders where product_id = second_product;
  select payment_method_id into strict saved_method_id from public.orders where id = first_order;
  update public.seller_payment_methods set account_number = '99999' where id = saved_method_id;
  proof := buyer::text || '/' || first_order::text || '/proof.jpg';
  shipment_prefix := seller::text || '/' || first_order::text || '/';
  insert into storage.objects values
    ('payment-proofs', proof),
    ('evidence', shipment_prefix || 'item.jpg'),
    ('evidence', shipment_prefix || 'package.jpg'),
    ('evidence', shipment_prefix || 'label.jpg');

  set local role authenticated;
  begin
    perform public.buyer_submit_payment_proof(first_order, null, proof || '.missing', 67500, now(), null);
    raise exception 'Bukti pembayaran yang hilang diterima';
  exception when raise_exception then
    if sqlerrm <> 'Foto bukti pembayaran wajib diunggah untuk pesanan ini' then raise; end if;
  end;
  perform public.buyer_submit_payment_proof(first_order, saved_method_id, proof, 67500, now(), null);
  perform public.buyer_cancel_pending_order(second_order, 'Batal uji');
  perform set_config('request.jwt.claim.sub', other_seller::text, true);
  begin
    perform public.seller_verify_payment(first_order, true, null);
    raise exception 'Penjual lain bisa memverifikasi';
  exception when raise_exception then
    if sqlerrm <> 'Forbidden' then raise; end if;
  end;

  perform set_config('request.jwt.claim.sub', seller::text, true);
  perform public.seller_verify_payment(first_order, false, 'Uji penolakan');
  perform set_config('request.jwt.claim.sub', buyer::text, true);
  perform public.buyer_submit_payment_proof(first_order, saved_method_id, proof, 67500, now(), null);
  perform set_config('request.jwt.claim.sub', seller::text, true);
  perform public.seller_verify_payment(first_order, true, null);
  begin
    perform public.seller_submit_shipment(first_order, 'JNE', 'JNE123',
      shipment_prefix || 'item.jpg', shipment_prefix || 'item.jpg', shipment_prefix || 'label.jpg');
    raise exception 'Bukti pengiriman duplikat diterima';
  exception when raise_exception then
    if sqlerrm <> 'Unggah tiga foto bukti berbeda untuk pesanan ini' then raise; end if;
  end;
  perform public.seller_submit_shipment(first_order, 'JNE', 'JNE123',
    shipment_prefix || 'item.jpg', shipment_prefix || 'package.jpg', shipment_prefix || 'label.jpg');
  perform set_config('request.jwt.claim.sub', buyer::text, true);
  perform public.buyer_confirm_delivery(first_order, null);

  reset role;
  if (select status from public.orders where id = first_order) <> 'completed'
      or (select status from public.orders where id = second_order) <> 'cancelled'
      or (select stock_quantity from public.products where id = second_product) <> 1
      or (select count(*) from public.order_timeline where order_id = first_order) <> 7
      or (select count(*) from public.shipment_evidence) <> 3
      or (select payment_method_snapshot->>'account_number' from public.orders where id = first_order) <> '12345'
      or exists (select 1 from public.notifications where reference_type is distinct from 'order') then
    raise exception 'Status, stok, riwayat, bukti pengiriman atau rute notifikasi salah';
  end if;

  -- Separate purchase exercises the dispute branch and admin resolution.
  set local role authenticated;
  result := public.checkout_cart_or_items(array[second_product],
    'Pembeli', '08123456789', 'Alamat sintetis', 'JNE', 'bank_transfer', null, 'dispute');
  second_order := (result->'order_ids'->>0)::uuid;
  proof := buyer::text || '/' || second_order::text || '/proof.jpg';
  reset role;
  insert into storage.objects values ('payment-proofs', proof);
  set local role authenticated;
  perform public.buyer_submit_payment_proof(second_order, null, proof, 77500, now(), null);
  perform set_config('request.jwt.claim.sub', other_seller::text, true);
  perform public.seller_verify_payment(second_order, true, null);
  perform set_config('request.jwt.claim.sub', buyer::text, true);
  dispute_id := (public.buyer_open_dispute(second_order, 'other', 'Deskripsi sengketa uji', '[]')->>'id')::uuid;
  perform set_config('request.jwt.claim.sub', admin::text, true);
  perform public.admin_resolve_dispute(dispute_id, 'resolved_cancelled', 'Putusan uji');
  reset role;

  if not exists (select 1 from public.order_disputes where id = dispute_id
      and status = 'resolved_cancelled' and manual_refund_status = 'pending')
      or (select status from public.orders where id = second_order) <> 'cancelled'
      or (select stock_quantity from public.products where id = second_product) <> 1
      or has_function_privilege('authenticated', 'public.expire_overdue_manual_payments()', 'EXECUTE')
      or not has_function_privilege('service_role', 'public.expire_overdue_manual_payments()', 'EXECUTE') then
    raise exception 'Penyelesaian sengketa, stok, atau izin pemeliharaan keliru';
  end if;
end
$test$;

rollback;
