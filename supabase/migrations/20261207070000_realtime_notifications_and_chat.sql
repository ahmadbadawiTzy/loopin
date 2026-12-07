-- ============================================================================
-- LOOPIN REAL-TIME NOTIFICATIONS, CHAT & ORDER ALERTS
-- 1. Ensure conversations, messages, notifications, and orders are in supabase_realtime
-- 2. Notify seller automatically on new order and order cancellation
-- ============================================================================

begin;

-- 1. Enable Realtime publication for chat, notifications, and orders
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'conversations'
    ) then
      alter publication supabase_realtime add table public.conversations;
    end if;

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
    ) then
      alter publication supabase_realtime add table public.messages;
    end if;

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'notifications'
    ) then
      alter publication supabase_realtime add table public.notifications;
    end if;

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'orders'
    ) then
      alter publication supabase_realtime add table public.orders;
    end if;
  end if;
end
$$;

-- 2. Notify seller on new order & order cancellation
create or replace function public.notify_seller_on_order_events()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if tg_op = 'INSERT' then
    if new.seller_id is not null then
      insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
      values (
        new.seller_id,
        'new_order',
        'Pesanan baru masuk',
        'Pesanan ' || new.order_number || ' untuk "' || coalesce(new.product_title, 'Produk') || '" menunggu pembayaran pembeli.',
        'order',
        new.id::text
      );
    end if;
  elsif tg_op = 'UPDATE' then
    if old.status is distinct from new.status and new.status = 'cancelled' and new.seller_id is not null then
      insert into public.notifications (user_id, type, title, body, reference_type, reference_id)
      values (
        new.seller_id,
        'order_cancelled',
        'Pesanan dibatalkan',
        'Pesanan ' || new.order_number || ' telah dibatalkan.',
        'order',
        new.id::text
      );
    end if;
  end if;

  return new;
end;
$$;

revoke all on function public.notify_seller_on_order_events() from public, anon, authenticated;

drop trigger if exists trg_notify_seller_on_order_events on public.orders;
create trigger trg_notify_seller_on_order_events
  after insert or update of status on public.orders
  for each row execute function public.notify_seller_on_order_events();

commit;
