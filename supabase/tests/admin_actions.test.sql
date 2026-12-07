\set ON_ERROR_STOP on
begin;

insert into public.profiles (id, role, account_status) values
  ('00000000-0000-0000-0000-000000000001', 'user', 'active'),
  ('00000000-0000-0000-0000-000000000004', 'admin', 'active');
insert into public.products (id, seller_id, title, price) values
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001', 'Produk uji admin', 50000);
insert into public.reports (id) values ('30000000-0000-0000-0000-000000000001');
alter table public.admin_logs add constraint test_audit_failure
  check (action <> 'toggle_category' or details->>'is_active' <> 'false');

do $test$
declare
  customer constant uuid := '00000000-0000-0000-0000-000000000001';
  admin constant uuid := '00000000-0000-0000-0000-000000000004';
  product constant uuid := '10000000-0000-0000-0000-000000000001';
  category constant text := 'kategori-uji';
  report constant uuid := '30000000-0000-0000-0000-000000000001';
begin
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', customer::text, true);
  begin
    perform public.loopin_admin_action('moderate_product', product::text, '{"status":"rejected"}');
    raise exception 'Aksi pengguna tanpa izin diterima';
  exception when insufficient_privilege then null;
  end;

  perform set_config('request.jwt.claim.sub', admin::text, true);
  perform public.loopin_admin_action('moderate_product', product::text, '{"status":"suspended","reason":"Penangguhan uji"}');
  perform public.loopin_admin_action('moderate_product', product::text, '{"status":"rejected","reason":"Moderasi uji"}');
  perform public.loopin_admin_action('set_user_status', customer::text, '{"status":"suspended","reason":"Status uji"}');
  perform public.loopin_admin_action('save_category', category,
    '{"name":"Kategori uji","slug":"kategori-uji","sort_order":0,"is_active":true}');
  perform public.loopin_admin_action('resolve_report', report::text, '{"status":"resolved","note":"Laporan uji"}');

  begin
    perform public.loopin_admin_action('toggle_category', category, '{"is_active":false}');
    raise exception 'Mutasi lolos walau log ditolak';
  exception when check_violation then null;
  end;
  begin
    perform public.loopin_admin_action('set_user_status', admin::text, '{"status":"suspended"}');
    raise exception 'Akun admin lain dapat ditangguhkan';
  exception when no_data_found then null;
  end;
  begin
    perform public.loopin_admin_action('resolve_report', report::text, '{"status":"dismissed","note":"Uji pengulangan"}');
    raise exception 'Laporan final diubah kembali';
  exception when no_data_found then null;
  end;

  reset role;
  if (select moderation_status from public.products where id = product) <> 'rejected'
      or (select account_status from public.profiles where id = customer) <> 'suspended'
      or (select status from public.reports where id = report) <> 'resolved'
      or not (select is_active from public.categories where id = category)
      or (select count(*) from public.admin_logs where admin_id = admin) <> 5 then
    raise exception 'Data atau audit log tidak konsisten';
  end if;
  update public.products set category_id = category where id = product;

  set local role authenticated;
  begin
    perform public.loopin_admin_action('delete_category', category);
    raise exception 'Kategori terpakai dihapus';
  exception when foreign_key_violation then null;
  end;
  reset role;
  update public.products set category_id = null where id = product;
  set local role authenticated;
  perform public.loopin_admin_action('delete_category', category);
  reset role;

  if exists (select 1 from public.categories where id = category)
      or not exists (select 1 from public.admin_logs where admin_id = admin
        and action = 'delete_category' and target_id = category::text)
      or has_function_privilege('anon', 'public.loopin_admin_action(text,text,jsonb)', 'EXECUTE') then
    raise exception 'Penghapusan kategori atau otorisasi salah';
  end if;
end
$test$;

rollback;
