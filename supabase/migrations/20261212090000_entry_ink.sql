-- Pencil pages: handwriting on an entry, stored as pen strokes.
--
-- One row per entry that has handwriting. strokes is a JSON array of
-- { "w": pen width, "p": [[x, y, pressure], ...] } on a page 1000 units
-- wide, so the ink redraws sharp at any size. It lives in its own table so
-- the feed never downloads ink it isn't showing.
--
-- Additive and safe to run more than once. Until it runs, the app hides
-- the Handwrite button and works as before.

create table if not exists public.entry_ink (
  entry_id uuid primary key references public.entries(id) on delete cascade,
  strokes jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.entry_ink enable row level security;
drop policy if exists "Owner only" on public.entry_ink;
create policy "Owner only" on public.entry_ink
  using (auth.email() = 'deadskyiv@gmail.com')
  with check (auth.email() = 'deadskyiv@gmail.com');
