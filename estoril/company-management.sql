-- Gestão integrada: equipe, convites, tarefas, metas, finanças e calendário anual.
-- Aplicada no projeto Supabase isolado axcagcecwtmmlkzeakrq em 2026-11-29.
create table if not exists public.estoril_team_profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
 display_name text not null,
 department text,
 role text not null default 'member' check (role in ('owner','admin','manager','member','viewer')),
 active boolean not null default true,
 created_at timestamptz not null default now(),
 unique (organization_id,id)
);
create table if not exists public.estoril_access_invites (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
 code_hash text not null unique,
 role text not null default 'member' check (role in ('admin','manager','member','viewer')),
 department text,
 label text,
 used_at timestamptz,
 used_by uuid references auth.users(id),
 expires_at timestamptz not null default (now() + interval '30 days'),
 created_at timestamptz not null default now()
);
alter table public.estoril_team_profiles add column if not exists login_handle text unique;
create table if not exists public.estoril_tasks (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
 title text not null, description text, area text not null default 'Geral',
 status text not null default 'backlog' check (status in ('backlog','todo','doing','review','done')),
 priority text not null default 'medium' check (priority in ('low','medium','high','urgent')),
 start_date date, due_date date, created_by uuid references auth.users(id), responsible_user_id uuid references auth.users(id),
 progress integer not null default 0 check (progress between 0 and 100), created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(), unique (organization_id,id)
);
create table if not exists public.estoril_task_assignees (
 organization_id uuid not null references public.estoril_organizations(id) on delete cascade, task_id uuid not null,
 user_id uuid not null references auth.users(id) on delete cascade, primary key (task_id,user_id),
 foreign key (organization_id,task_id) references public.estoril_tasks(organization_id,id) on delete cascade
);
create table if not exists public.estoril_goals (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
 title text not null, area text not null default 'Geral', description text, metric text, target_value numeric(14,2),
 current_value numeric(14,2) not null default 0, unit text, start_date date, due_date date, owner_user_id uuid references auth.users(id),
 status text not null default 'active' check (status in ('planned','active','at_risk','completed','cancelled')),
 created_at timestamptz not null default now(), unique (organization_id,id)
);
create table if not exists public.estoril_financial_entries (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
 entry_type text not null check (entry_type in ('income','expense','investment')), description text not null, category text not null,
 amount numeric(14,2) not null check (amount >= 0), due_date date, paid_at date,
 status text not null default 'planned' check (status in ('planned','pending','paid','overdue','cancelled')),
 cost_center text, responsible_user_id uuid references auth.users(id), notes text, created_at timestamptz not null default now()
);
create table if not exists public.estoril_calendar_events (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
 title text not null, event_type text not null default 'commercial' check (event_type in ('commercial','marketing','financial','production','people','institutional','other')),
 start_date date not null, end_date date, description text, budget numeric(14,2), responsible_user_id uuid references auth.users(id),
 status text not null default 'planned' check (status in ('planned','in_progress','completed','cancelled')), created_at timestamptz not null default now()
);
create table if not exists public.estoril_monthly_plans (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.estoril_organizations(id) on delete cascade,
 year integer not null, month integer not null check (month between 1 and 12), area text not null, title text not null,
 objective text, budget_planned numeric(14,2), target_revenue numeric(14,2), responsible_user_id uuid references auth.users(id),
 status text not null default 'planned' check (status in ('planned','active','completed','cancelled')),
 created_at timestamptz not null default now(), unique (organization_id,year,month,area,title)
);
-- RLS: every active organization member can see the shared workspace and collaborate.
alter table public.estoril_team_profiles enable row level security;
alter table public.estoril_access_invites enable row level security;
alter table public.estoril_tasks enable row level security;
alter table public.estoril_task_assignees enable row level security;
alter table public.estoril_goals enable row level security;
alter table public.estoril_financial_entries enable row level security;
alter table public.estoril_calendar_events enable row level security;
alter table public.estoril_monthly_plans enable row level security;
revoke all on public.estoril_team_profiles,public.estoril_access_invites,public.estoril_tasks,public.estoril_task_assignees,public.estoril_goals,public.estoril_financial_entries,public.estoril_calendar_events,public.estoril_monthly_plans from anon,authenticated;
grant select on public.estoril_team_profiles to authenticated;
grant select,insert,update,delete on public.estoril_tasks,public.estoril_task_assignees,public.estoril_goals,public.estoril_financial_entries,public.estoril_calendar_events,public.estoril_monthly_plans to authenticated;
create policy "estoril team profile visible to organization" on public.estoril_team_profiles for select to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_team_profiles.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can read tasks" on public.estoril_tasks for select to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_tasks.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can create tasks" on public.estoril_tasks for insert to authenticated with check (exists(select 1 from public.estoril_members m where m.organization_id=estoril_tasks.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can update tasks" on public.estoril_tasks for update to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_tasks.organization_id and m.user_id=(select auth.uid()))) with check (exists(select 1 from public.estoril_members m where m.organization_id=estoril_tasks.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can delete tasks" on public.estoril_tasks for delete to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_tasks.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can read task assignees" on public.estoril_task_assignees for select to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_task_assignees.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can manage task assignees" on public.estoril_task_assignees for all to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_task_assignees.organization_id and m.user_id=(select auth.uid()))) with check (exists(select 1 from public.estoril_members m where m.organization_id=estoril_task_assignees.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can read goals" on public.estoril_goals for select to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_goals.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can manage goals" on public.estoril_goals for all to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_goals.organization_id and m.user_id=(select auth.uid()))) with check (exists(select 1 from public.estoril_members m where m.organization_id=estoril_goals.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can read finances" on public.estoril_financial_entries for select to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_financial_entries.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can manage finances" on public.estoril_financial_entries for all to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_financial_entries.organization_id and m.user_id=(select auth.uid()))) with check (exists(select 1 from public.estoril_members m where m.organization_id=estoril_financial_entries.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can read calendar" on public.estoril_calendar_events for select to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_calendar_events.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can manage calendar" on public.estoril_calendar_events for all to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_calendar_events.organization_id and m.user_id=(select auth.uid()))) with check (exists(select 1 from public.estoril_members m where m.organization_id=estoril_calendar_events.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can read monthly plans" on public.estoril_monthly_plans for select to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_monthly_plans.organization_id and m.user_id=(select auth.uid())));
create policy "estoril team can manage monthly plans" on public.estoril_monthly_plans for all to authenticated using (exists(select 1 from public.estoril_members m where m.organization_id=estoril_monthly_plans.organization_id and m.user_id=(select auth.uid()))) with check (exists(select 1 from public.estoril_members m where m.organization_id=estoril_monthly_plans.organization_id and m.user_id=(select auth.uid())));
