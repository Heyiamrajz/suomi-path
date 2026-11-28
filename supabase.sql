create table if not exists public.learning_progress (user_id uuid primary key references auth.users(id) on delete cascade, progress jsonb not null, updated_at timestamptz not null default now());
alter table public.learning_progress enable row level security;
revoke all on public.learning_progress from anon;
grant select,insert,update on public.learning_progress to authenticated;
create policy "own read" on public.learning_progress for select to authenticated using (auth.uid()=user_id);
create policy "own insert" on public.learning_progress for insert to authenticated with check (auth.uid()=user_id);
create policy "own update" on public.learning_progress for update to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);