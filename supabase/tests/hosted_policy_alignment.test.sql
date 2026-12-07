\set ON_ERROR_STOP on
begin;

do $test$
begin
  if not exists (
    select 1 from pg_trigger
    where tgrelid = 'public.profiles'::regclass
      and tgname = 'trigger_protect_profile_fields'
      and (tgtype & 4) <> 0 and (tgtype & 16) <> 0
  ) then
    raise exception 'Profile insert and update guard must be installed';
  end if;

  if has_table_privilege('authenticated', 'public.profiles', 'DELETE')
      or has_table_privilege('authenticated', 'public.admin_logs', 'INSERT,UPDATE,DELETE')
      or has_function_privilege('authenticated', 'public.create_marketplace_order(uuid,text,text)', 'EXECUTE')
      or has_function_privilege('anon', 'public.buyer_submit_payment_proof(uuid,uuid,text,integer,timestamptz,text)', 'EXECUTE')
      or not has_function_privilege('authenticated', 'public.buyer_submit_payment_proof(uuid,uuid,text,integer,timestamptz,text)', 'EXECUTE') then
    raise exception 'Database grants must route mutations through the supported RPCs';
  end if;
end
$test$;

insert into public.profiles (id, role, account_status, full_name)
values ('00000000-0000-0000-0000-000000000001', 'user', 'active', 'Fixture');
grant select, update on public.profiles to authenticated;
set local role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', true);
update public.profiles set full_name = 'Fixture updated'
where id = '00000000-0000-0000-0000-000000000001';
reset role;
do $test$
begin
  if not exists (
    select 1 from public.profiles where id = '00000000-0000-0000-0000-000000000001'
      and full_name = 'Fixture updated' and account_status = 'active' and role = 'user'
  ) then
    raise exception 'Ordinary profile edits must continue to work';
  end if;
end
$test$;

rollback;
