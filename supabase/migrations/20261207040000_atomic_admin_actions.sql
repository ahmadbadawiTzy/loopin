begin;

alter table public.categories
  add column if not exists slug text,
  add column if not exists updated_at timestamptz not null default now();

create policy loopin_categories_select_admin on public.categories
  for select to authenticated using (public.is_active_admin());

create function public.loopin_admin_action(
  p_action text,
  p_target_id text,
  p_values jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_admin uuid := auth.uid();
  v_target_type text;
  v_details jsonb;
  v_status text := p_values->>'status';
  v_reason text := nullif(trim(p_values->>'reason'), '');
  v_name text := nullif(trim(p_values->>'name'), '');
  v_slug text := nullif(trim(p_values->>'slug'), '');
  v_is_active boolean := (p_values->>'is_active')::boolean;
  v_note text := nullif(trim(p_values->>'note'), '');
begin
  if v_admin is null or not public.is_active_admin() then
    raise insufficient_privilege using message = 'Hanya admin aktif yang dapat menjalankan aksi ini.';
  end if;

  case p_action
    when 'moderate_product' then
      if v_status is null or v_status not in ('pending', 'approved', 'rejected', 'suspended') then
        raise exception 'Status moderasi tidak valid.';
      end if;
      update public.products
      set moderation_status = v_status, moderation_reason = v_reason,
          moderated_by = v_admin, moderated_at = now(), updated_at = now()
      where id = p_target_id::uuid;
      v_target_type := 'product';
      v_details := jsonb_build_object('status', v_status, 'reason', v_reason);

    when 'set_user_status' then
      if v_status is null or v_status not in ('active', 'suspended') then
        raise exception 'Status akun tidak valid.';
      end if;
      update public.profiles
      set account_status = v_status, status_reason = v_reason,
          status_changed_by = v_admin, status_changed_at = now(), updated_at = now()
      where id = p_target_id::uuid and role <> 'admin';
      v_target_type := 'user';
      v_details := jsonb_build_object('account_status', v_status, 'reason', v_reason);

    when 'save_category' then
      if v_name is null or v_slug is null or v_is_active is null then
        raise exception 'Nama, slug, dan status kategori wajib diisi.';
      end if;
      insert into public.categories (id, name, slug, sort_order, is_active, updated_at)
      values (p_target_id, v_name, v_slug, (p_values->>'sort_order')::integer, v_is_active, now())
      on conflict (id) do update
      set name = excluded.name, slug = excluded.slug, sort_order = excluded.sort_order,
          is_active = excluded.is_active, updated_at = excluded.updated_at;
      v_target_type := 'category';
      v_details := jsonb_build_object('name', v_name, 'is_active', v_is_active);

    when 'toggle_category' then
      if v_is_active is null then raise exception 'Status kategori wajib diisi.'; end if;
      update public.categories set is_active = v_is_active, updated_at = now()
      where id = p_target_id;
      v_target_type := 'category';
      v_details := jsonb_build_object('is_active', v_is_active);

    when 'delete_category' then
      perform 1 from public.categories where id = p_target_id for update;
      if not found then raise no_data_found using message = 'Kategori tidak ditemukan.'; end if;
      if exists (select 1 from public.products where category_id = p_target_id) then
        raise foreign_key_violation using message = 'Kategori masih dipakai oleh produk. Nonaktifkan kategori atau pindahkan produknya terlebih dahulu.';
      end if;
      delete from public.categories where id = p_target_id;
      v_target_type := 'category';
      v_details := jsonb_build_object('deleted', true);

    when 'resolve_report' then
      if v_status is null or v_status not in ('reviewed', 'resolved', 'dismissed') or v_note is null then
        raise exception 'Status dan catatan laporan wajib valid.';
      end if;
      update public.reports
      set status = v_status, handled_by = v_admin, handled_at = now(),
          resolution_note = v_note, updated_at = now()
      where id = p_target_id::uuid and status not in ('resolved', 'dismissed');
      v_target_type := 'report';
      v_details := jsonb_build_object('status', v_status, 'note', v_note);

    else
      raise exception 'Aksi admin tidak dikenal.';
  end case;

  if not found then raise no_data_found using message = 'Data tidak ditemukan atau sudah diproses.'; end if;
  insert into public.admin_logs (admin_id, action, target_type, target_id, details)
  values (v_admin, p_action, v_target_type, p_target_id, v_details);
end;
$$;

revoke all on function public.loopin_admin_action(text, text, jsonb) from public, anon, authenticated;
grant execute on function public.loopin_admin_action(text, text, jsonb) to authenticated;

commit;
