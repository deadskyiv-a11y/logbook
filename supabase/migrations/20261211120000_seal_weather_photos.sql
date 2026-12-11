-- Redesign, December 2026: sealed letters, weather at the moment of writing,
-- and photos on entries.
--
-- Everything here is additive. No existing row or column is changed, and the
-- app keeps working before this runs: it detects the missing columns and
-- table and simply hides sealing, weather and photos until they exist.
--
-- Safe to run more than once.

-- 1. Entries: a sealed-until date and the weather captured when saving.
alter table public.entries
  add column if not exists seal_until timestamptz,
  add column if not exists weather jsonb;

-- 2. Photos. Files live in the private "entry-photos" storage bucket; this
--    table records which files belong to which entry, in order.
create table if not exists public.entry_photos (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null references public.entries(id) on delete cascade,
  position int not null default 0,
  path_full text not null,
  path_thumb text not null,
  width int,
  height int,
  bytes int,
  created_at timestamptz not null default now()
);
create index if not exists entry_photos_entry_idx on public.entry_photos (entry_id, position);

alter table public.entry_photos enable row level security;
drop policy if exists "Owner only" on public.entry_photos;
create policy "Owner only" on public.entry_photos
  using (auth.email() = 'deadskyiv@gmail.com')
  with check (auth.email() = 'deadskyiv@gmail.com');

-- 3. Storage bucket: private, images only, 5 MB ceiling per file. The app
--    shrinks photos to a few hundred KB before upload, so the ceiling only
--    stops mistakes.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('entry-photos', 'entry-photos', false, 5242880, array['image/webp', 'image/jpeg', 'image/png'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Logbook photos owner read" on storage.objects;
drop policy if exists "Logbook photos owner write" on storage.objects;
drop policy if exists "Logbook photos owner update" on storage.objects;
drop policy if exists "Logbook photos owner delete" on storage.objects;
create policy "Logbook photos owner read" on storage.objects for select
  using (bucket_id = 'entry-photos' and auth.email() = 'deadskyiv@gmail.com');
create policy "Logbook photos owner write" on storage.objects for insert
  with check (bucket_id = 'entry-photos' and auth.email() = 'deadskyiv@gmail.com');
create policy "Logbook photos owner update" on storage.objects for update
  using (bucket_id = 'entry-photos' and auth.email() = 'deadskyiv@gmail.com');
create policy "Logbook photos owner delete" on storage.objects for delete
  using (bucket_id = 'entry-photos' and auth.email() = 'deadskyiv@gmail.com');
