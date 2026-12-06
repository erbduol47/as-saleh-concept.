-- A.S.Saleh Concept marketplace schema
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  full_name text default '',
  role text not null default 'buyer' check (role in ('buyer','seller','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  description text default '',
  category text not null default 'Other',
  price numeric(14,2) not null check (price >= 0),
  image_url text default '',
  location text default '',
  status text not null default 'active' check (status in ('active','paused','sold')),
  created_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings(id),
  buyer_id uuid not null references public.profiles(id),
  seller_id uuid not null references public.profiles(id),
  quantity integer not null default 1 check (quantity > 0),
  message text default '',
  status text not null default 'pending' check (status in ('pending','accepted','declined','completed','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.sales (
  id uuid primary key default gen_random_uuid(),
  order_id uuid unique not null references public.orders(id) on delete cascade,
  seller_id uuid not null references public.profiles(id),
  amount numeric(14,2) not null check (amount >= 0),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, full_name)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'full_name',''))
  on conflict (id) do update set email = excluded.email;
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.orders enable row level security;
alter table public.sales enable row level security;

drop policy if exists "Profiles readable by self or admin" on public.profiles;
create policy "Profiles readable by self or admin" on public.profiles for select using (id = auth.uid() or public.is_admin());
drop policy if exists "Users update own basic profile" on public.profiles;
create policy "Users update own basic profile" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid() and role = (select p.role from public.profiles p where p.id = auth.uid()));
drop policy if exists "Public can read active listings" on public.listings;
create policy "Public can read active listings" on public.listings for select using (status = 'active' or seller_id = auth.uid() or public.is_admin());
drop policy if exists "Sellers create listings" on public.listings;
create policy "Sellers create listings" on public.listings for insert with check (seller_id = auth.uid() and exists(select 1 from public.profiles where id = auth.uid() and role in ('seller','admin')));
drop policy if exists "Sellers update own listings" on public.listings;
create policy "Sellers update own listings" on public.listings for update using (seller_id = auth.uid() or public.is_admin()) with check (seller_id = auth.uid() or public.is_admin());
drop policy if exists "Buyers create own orders" on public.orders;
create policy "Buyers create own orders" on public.orders for insert with check (buyer_id = auth.uid() and exists(select 1 from public.listings l where l.id = listing_id and l.status = 'active' and l.seller_id = seller_id));
drop policy if exists "Buyer and seller read own orders" on public.orders;
create policy "Buyer and seller read own orders" on public.orders for select using (buyer_id = auth.uid() or seller_id = auth.uid() or public.is_admin());
drop policy if exists "Seller updates order status" on public.orders;
create policy "Seller updates order status" on public.orders for update using (seller_id = auth.uid() or public.is_admin()) with check (seller_id = auth.uid() or public.is_admin());
drop policy if exists "Seller reads own sales" on public.sales;
create policy "Seller reads own sales" on public.sales for select using (seller_id = auth.uid() or public.is_admin());
drop policy if exists "Admin reads all sales" on public.sales;
create policy "Admin reads all sales" on public.sales for all using (public.is_admin()) with check (public.is_admin());

create index if not exists listings_status_created_idx on public.listings(status, created_at desc);
create index if not exists listings_seller_idx on public.listings(seller_id);
create index if not exists orders_buyer_idx on public.orders(buyer_id, created_at desc);
create index if not exists orders_seller_idx on public.orders(seller_id, created_at desc);