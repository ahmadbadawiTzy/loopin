-- Stand-in for the absent legacy order policy, limited to disposable tests.
alter table public.orders enable row level security;
create policy fixture_orders_participants on public.orders for select to authenticated
using ((select auth.uid()) in (buyer_id, seller_id) or public.is_active_admin());
notify pgrst, 'reload schema';

-- The Flutter catalog reads public names through the deployed hardening view.
create view public.public_profiles as
select id, full_name, city, avatar_url, created_at
from public.profiles
where account_status = 'active';
grant select on public.public_profiles to anon, authenticated;
notify pgrst, 'reload schema';
