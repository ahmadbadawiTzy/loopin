-- Minimal legacy schema for the marketplace RPC regression only.
-- Run in a disposable PostgreSQL database. The historical Loopin baseline is separate.
create role anon;
create role authenticated;
create role service_role;
create schema auth;
create schema storage;
grant usage on schema auth, storage to authenticated;
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
create function storage.foldername(path text) returns text[] language sql immutable as $$
  select (string_to_array(path, '/'))[1:cardinality(string_to_array(path, '/'))-1]
$$;
create table storage.buckets (
  id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]
);
create table storage.objects (
  bucket_id text references storage.buckets, name text, primary key (bucket_id, name)
);
alter table storage.objects enable row level security;
create table public.profiles (
  id uuid primary key, role text not null, account_status text not null, full_name text, email text, city text, avatar_url text,
  created_at timestamptz not null default now()
);
create function public.is_active_admin() returns boolean language sql stable security definer
set search_path = public, pg_temp as $$
  select exists (select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and account_status = 'active')
$$;
alter table public.profiles
  add column status_reason text,
  add column status_changed_at timestamptz,
  add column status_changed_by uuid,
  add column updated_at timestamptz not null default now();

create table public.categories (
  id text primary key, name text not null, icon_name text,
  sort_order integer, is_active boolean, created_at timestamptz default now()
);
alter table public.categories enable row level security;
create table public.products (
  id uuid primary key default gen_random_uuid(), seller_id uuid not null references profiles,
  title text not null, price integer not null, status text not null default 'available',
  moderation_status text not null default 'approved', moderation_reason text, moderated_by uuid,
  moderated_at timestamptz, category_id text references categories,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.product_images (
  product_id uuid not null references products, download_url text not null, sort_order integer
);
create table public.orders (
  id uuid primary key default gen_random_uuid(), order_number text unique not null,
  product_id uuid references products, buyer_id uuid references profiles, seller_id uuid references profiles,
  product_title text, product_price integer, product_image_url text, quantity integer, subtotal integer,
  total_amount integer, payment_method text, shipping_address text, notes text, status text not null,
  rejection_reason text, cancellation_reason text, confirmed_at timestamptz, completed_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.reports (
  id uuid primary key, status text not null default 'pending', handled_by uuid,
  target_label text, target_type text, reporter_id uuid, product_id uuid, reason text,
  description text, created_at timestamptz default now(),
  handled_at timestamptz, resolution_note text, updated_at timestamptz default now()
);
create table public.admin_logs (
  admin_id uuid, action text, target_type text, target_id text, details jsonb
);
create function public.create_marketplace_order(uuid, text, text) returns void language plpgsql as $$
begin raise exception 'Legacy RPC unavailable in this fixture'; end
$$;
create function public.update_order_status(uuid, text, text) returns void language plpgsql as $$
begin raise exception 'Legacy RPC unavailable in this fixture'; end
$$;
