-- Estoril Gestão: schema inicial isolado para a operação da Chocolates Estoril.
-- Aplicar somente em um projeto Supabase próprio da Estoril, nunca no projeto financeiro pessoal.
create extension if not exists pgcrypto;

create table if not exists public.estoril_organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  logo_url text,
  brand_primary text not null default '#073B70',
  brand_secondary text not null default '#0875A9',
  brand_accent text not null default '#C7953E',
  created_at timestamptz not null default now()
);

create table if not exists public.estoril_members (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'operator' check (role in ('owner','admin','purchasing','production','viewer')),
  created_at timestamptz not null default now(),
  unique (organization_id, user_id)
);

create table if not exists public.estoril_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  sku text,
  name text not null,
  category text not null check (category in ('raw_material','packaging','consumable','support_material')),
  base_unit text not null check (base_unit in ('kg','g','l','ml','unit')),
  quantity_on_hand numeric(14,3) not null default 0 check (quantity_on_hand >= 0),
  minimum_quantity numeric(14,3) not null default 0 check (minimum_quantity >= 0),
  average_unit_cost numeric(14,4) not null default 0 check (average_unit_cost >= 0),
  expiry_tracking boolean not null default false,
  active boolean not null default true,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, sku),
  unique (organization_id, id)
);

create table if not exists public.estoril_suppliers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  name text not null,
  contact_name text,
  phone text,
  email text,
  payment_terms text,
  minimum_order_value numeric(14,2) not null default 0,
  average_lead_days integer not null default 0,
  notes text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (organization_id, id)
);

create table if not exists public.estoril_supplier_quotes (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  item_id uuid not null,
  supplier_id uuid not null,
  quoted_at date not null default current_date,
  package_quantity numeric(14,4) not null check (package_quantity > 0),
  package_unit text not null check (package_unit in ('kg','g','l','ml','unit')),
  package_price numeric(14,2) not null check (package_price >= 0),
  freight_allocated numeric(14,2) not null default 0 check (freight_allocated >= 0),
  taxes_allocated numeric(14,2) not null default 0 check (taxes_allocated >= 0),
  minimum_packages numeric(14,2) not null default 1 check (minimum_packages > 0),
  delivery_days integer,
  notes text,
  created_at timestamptz not null default now(),
  foreign key (organization_id, item_id) references public.estoril_items(organization_id,id),
  foreign key (organization_id, supplier_id) references public.estoril_suppliers(organization_id,id)
);

create table if not exists public.estoril_inventory_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  item_id uuid not null,
  movement_type text not null check (movement_type in ('in','out','adjustment')),
  quantity numeric(14,3) not null check (quantity > 0),
  unit_cost numeric(14,4) check (unit_cost is null or unit_cost >= 0),
  lot_code text,
  expires_on date,
  occurred_at timestamptz not null default now(),
  reason text not null,
  reference_code text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (organization_id, item_id) references public.estoril_items(organization_id,id)
);

create table if not exists public.estoril_purchase_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  supplier_id uuid not null,
  order_number text not null,
  status text not null default 'draft' check (status in ('draft','pending_approval','approved','sent','partially_received','received','cancelled')),
  ordered_on date not null default current_date,
  expected_on date,
  freight numeric(14,2) not null default 0,
  notes text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique (organization_id, order_number),
  unique (organization_id, id),
  foreign key (organization_id, supplier_id) references public.estoril_suppliers(organization_id,id)
);

create table if not exists public.estoril_purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  purchase_order_id uuid not null,
  item_id uuid not null,
  package_quantity numeric(14,3) not null check (package_quantity > 0),
  package_unit text not null check (package_unit in ('kg','g','l','ml','unit')),
  package_price numeric(14,2) not null check (package_price >= 0),
  received_quantity numeric(14,3) not null default 0 check (received_quantity >= 0),
  foreign key (organization_id, purchase_order_id) references public.estoril_purchase_orders(organization_id,id),
  foreign key (organization_id, item_id) references public.estoril_items(organization_id,id)
);

create table if not exists public.estoril_recipes (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  name text not null,
  sku text,
  yield_quantity numeric(14,3) not null check (yield_quantity > 0),
  yield_unit text not null default 'unit',
  instructions text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (organization_id, id)
);

create table if not exists public.estoril_recipe_ingredients (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  recipe_id uuid not null,
  item_id uuid not null,
  quantity_required numeric(14,4) not null check (quantity_required > 0),
  unit text not null check (unit in ('kg','g','l','ml','unit')),
  foreign key (organization_id, recipe_id) references public.estoril_recipes(organization_id,id) on delete cascade,
  foreign key (organization_id, item_id) references public.estoril_items(organization_id,id)
);

create table if not exists public.estoril_production_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  recipe_id uuid not null,
  order_number text not null,
  planned_quantity numeric(14,3) not null check (planned_quantity > 0),
  produced_quantity numeric(14,3),
  status text not null default 'planned' check (status in ('planned','in_progress','completed','cancelled')),
  planned_for date,
  started_at timestamptz,
  completed_at timestamptz,
  responsible_user_id uuid references auth.users(id),
  notes text,
  created_at timestamptz not null default now(),
  unique (organization_id, order_number),
  foreign key (organization_id, recipe_id) references public.estoril_recipes(organization_id,id)
);

create table if not exists public.estoril_finished_lots (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  production_order_id uuid,
  recipe_id uuid not null,
  lot_code text not null,
  manufactured_on date not null,
  expires_on date,
  quantity_available numeric(14,3) not null default 0 check (quantity_available >= 0),
  created_at timestamptz not null default now(),
  unique (organization_id, lot_code),
  foreign key (organization_id, production_order_id) references public.estoril_production_orders(organization_id,id),
  foreign key (organization_id, recipe_id) references public.estoril_recipes(organization_id,id)
);

create table if not exists public.estoril_audit_log (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
  user_id uuid references auth.users(id),
  action text not null,
  entity_type text not null,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Membership is the tenant boundary. Membership records are provisioned by an owner
-- through the Supabase dashboard/SQL editor; users can only read their own membership.
alter table public.estoril_organizations enable row level security;
alter table public.estoril_members enable row level security;
alter table public.estoril_items enable row level security;
alter table public.estoril_suppliers enable row level security;
alter table public.estoril_supplier_quotes enable row level security;
alter table public.estoril_inventory_movements enable row level security;
alter table public.estoril_purchase_orders enable row level security;
alter table public.estoril_purchase_order_items enable row level security;
alter table public.estoril_recipes enable row level security;
alter table public.estoril_recipe_ingredients enable row level security;
alter table public.estoril_production_orders enable row level security;
alter table public.estoril_finished_lots enable row level security;
alter table public.estoril_audit_log enable row level security;

revoke all on public.estoril_organizations, public.estoril_members, public.estoril_items,
 public.estoril_suppliers, public.estoril_supplier_quotes, public.estoril_inventory_movements,
 public.estoril_purchase_orders, public.estoril_purchase_order_items, public.estoril_recipes,
 public.estoril_recipe_ingredients, public.estoril_production_orders, public.estoril_finished_lots,
 public.estoril_audit_log from anon, authenticated;

grant select on public.estoril_organizations, public.estoril_members to authenticated;
grant select, insert, update, delete on public.estoril_items, public.estoril_suppliers,
 public.estoril_supplier_quotes, public.estoril_purchase_orders, public.estoril_purchase_order_items,
 public.estoril_recipes, public.estoril_recipe_ingredients, public.estoril_production_orders,
 public.estoril_finished_lots to authenticated;
grant select, insert on public.estoril_inventory_movements, public.estoril_audit_log to authenticated;

create policy "estoril members read own membership" on public.estoril_members
 for select to authenticated using (user_id = (select auth.uid()));

create policy "estoril members read their organization" on public.estoril_organizations
 for select to authenticated using (
  exists (select 1 from public.estoril_members m
   where m.organization_id = id and m.user_id = (select auth.uid()))
);

do $$
declare t text;
begin
 foreach t in array array[
  'estoril_items','estoril_suppliers','estoril_supplier_quotes',
  'estoril_inventory_movements','estoril_purchase_orders','estoril_purchase_order_items',
  'estoril_recipes','estoril_recipe_ingredients','estoril_production_orders',
  'estoril_finished_lots','estoril_audit_log'
 ] loop
  execute format('create policy %I on public.%I for select to authenticated using (exists (select 1 from public.estoril_members m where m.organization_id = public.%I.organization_id and m.user_id = (select auth.uid())))', t || '_member_select', t, t);
  if t not in ('estoril_inventory_movements','estoril_audit_log') then
   execute format('create policy %I on public.%I for insert to authenticated with check (exists (select 1 from public.estoril_members m where m.organization_id = public.%I.organization_id and m.user_id = (select auth.uid())))', t || '_member_insert', t, t);
   execute format('create policy %I on public.%I for update to authenticated using (exists (select 1 from public.estoril_members m where m.organization_id = public.%I.organization_id and m.user_id = (select auth.uid()))) with check (exists (select 1 from public.estoril_members m where m.organization_id = public.%I.organization_id and m.user_id = (select auth.uid())))', t || '_member_update', t, t, t);
   execute format('create policy %I on public.%I for delete to authenticated using (exists (select 1 from public.estoril_members m where m.organization_id = public.%I.organization_id and m.user_id = (select auth.uid())))', t || '_member_delete', t, t);
  else
   execute format('create policy %I on public.%I for insert to authenticated with check (exists (select 1 from public.estoril_members m where m.organization_id = public.%I.organization_id and m.user_id = (select auth.uid())))', t || '_member_insert', t);
  end if;
 end loop;
end $$;

create index if not exists estoril_items_org_category_idx on public.estoril_items(organization_id, category);
create index if not exists estoril_items_org_name_idx on public.estoril_items(organization_id, name);
create index if not exists estoril_quotes_item_date_idx on public.estoril_supplier_quotes(organization_id, item_id, quoted_at desc);
create index if not exists estoril_movements_item_date_idx on public.estoril_inventory_movements(organization_id, item_id, occurred_at desc);
create index if not exists estoril_purchase_status_idx on public.estoril_purchase_orders(organization_id, status);
create index if not exists estoril_lots_expiry_idx on public.estoril_finished_lots(organization_id, expires_on);
create index if not exists estoril_members_user_idx on public.estoril_members(user_id);

-- Movement ledger updates the on-hand balance transactionally.
create or replace function public.estoril_apply_inventory_movement()
returns trigger
language plpgsql
set search_path = public
as $$
declare current_qty numeric(14,3);
begin
 select quantity_on_hand into current_qty
 from public.estoril_items
 where id = new.item_id and organization_id = new.organization_id
 for update;
 if not found then raise exception 'Item não encontrado nesta organização.'; end if;
 if new.movement_type = 'in' then
  update public.estoril_items
   set quantity_on_hand = quantity_on_hand + new.quantity,
       average_unit_cost = case when new.unit_cost is null then average_unit_cost
         else ((quantity_on_hand * average_unit_cost) + (new.quantity * new.unit_cost)) / nullif(quantity_on_hand + new.quantity,0) end,
       updated_at = now()
   where id = new.item_id and organization_id = new.organization_id;
 elsif new.movement_type = 'out' then
  if current_qty < new.quantity then raise exception 'Estoque insuficiente para esta saída.'; end if;
  update public.estoril_items set quantity_on_hand = quantity_on_hand - new.quantity, updated_at = now()
   where id = new.item_id and organization_id = new.organization_id;
 else
  update public.estoril_items set quantity_on_hand = new.quantity, updated_at = now()
   where id = new.item_id and organization_id = new.organization_id;
 end if;
 return new;
end $$;
create trigger estoril_inventory_movement_balance
 after insert on public.estoril_inventory_movements
 for each row execute function public.estoril_apply_inventory_movement();

-- Bootstrap instructions:
-- 1) Create the organization row.
-- 2) Have the first Estoril user sign up through Supabase Auth.
-- 3) Insert their auth.users.id into estoril_members with role='owner'.
-- Never expose the Supabase service-role key in the browser.
