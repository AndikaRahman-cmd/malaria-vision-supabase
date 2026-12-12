-- =====================================================================
-- MalariaVision Lab - Skema Supabase
-- Jalankan SELURUH file ini di: Supabase Dashboard > SQL Editor > New query
-- Aman dijalankan ulang (idempotent).
-- =====================================================================

-- 1) TABEL PROFIL (satu baris per user, terhubung ke auth.users)
create table if not exists public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  full_name  text not null default '',
  role       text not null default 'Tenaga Medis',
  created_at timestamptz not null default now()
);

-- 2) TABEL RIWAYAT SCAN
create table if not exists public.scans (
  id                  uuid primary key default gen_random_uuid(),
  user_id             uuid not null references auth.users (id) on delete cascade,
  sample_code         text,
  notes               text,
  method              text not null check (method in ('b0','b1','b2','p1')),
  classifier          text not null check (classifier in ('svm','knn')),
  prediction          text not null,
  confidence          numeric(5,2) not null,
  mask_status         text,
  is_production_model boolean not null default false,
  features            jsonb not null default '{}'::jsonb,
  timing              jsonb not null default '{}'::jsonb,
  image_path          text,
  mask_path           text,
  created_at          timestamptz not null default now()
);

create index if not exists scans_user_created_idx
  on public.scans (user_id, created_at desc);

-- 3) TRIGGER: otomatis buat profil saat user mendaftar
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'role', 'Tenaga Medis')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 4) ROW LEVEL SECURITY: setiap user hanya akses datanya sendiri
alter table public.profiles enable row level security;
alter table public.scans    enable row level security;

drop policy if exists "profiles_select_own" on public.profiles;
drop policy if exists "profiles_insert_own" on public.profiles;
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
  for select using (auth.uid() = id);
create policy "profiles_insert_own" on public.profiles
  for insert with check (auth.uid() = id);
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "scans_select_own" on public.scans;
drop policy if exists "scans_insert_own" on public.scans;
drop policy if exists "scans_update_own" on public.scans;
drop policy if exists "scans_delete_own" on public.scans;
create policy "scans_select_own" on public.scans
  for select using (auth.uid() = user_id);
create policy "scans_insert_own" on public.scans
  for insert with check (auth.uid() = user_id);
create policy "scans_update_own" on public.scans
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "scans_delete_own" on public.scans
  for delete using (auth.uid() = user_id);

-- 5) STORAGE: bucket privat untuk foto & mask
--    File disimpan di path "<user_id>/nama_file"
insert into storage.buckets (id, name, public)
values ('scan-images', 'scan-images', false)
on conflict (id) do nothing;

drop policy if exists "scan_images_select_own" on storage.objects;
drop policy if exists "scan_images_insert_own" on storage.objects;
drop policy if exists "scan_images_update_own" on storage.objects;
drop policy if exists "scan_images_delete_own" on storage.objects;

create policy "scan_images_select_own" on storage.objects
  for select to authenticated
  using (bucket_id = 'scan-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "scan_images_insert_own" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'scan-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "scan_images_update_own" on storage.objects
  for update to authenticated
  using (bucket_id = 'scan-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "scan_images_delete_own" on storage.objects
  for delete to authenticated
  using (bucket_id = 'scan-images' and (storage.foldername(name))[1] = auth.uid()::text);

-- =====================================================================
-- 6) TABEL PASIEN (CRUD utama)  -- jalankan bagian ini juga
-- =====================================================================
create table if not exists public.patients (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references auth.users (id) on delete cascade,
  medical_record_no text not null,
  full_name         text not null,
  age               int  not null check (age between 0 and 120),
  gender            text not null check (gender in ('L','P')),
  complaint         text,
  created_at        timestamptz not null default now(),
  unique (user_id, medical_record_no)
);

alter table public.patients enable row level security;

drop policy if exists "patients_select_own" on public.patients;
drop policy if exists "patients_insert_own" on public.patients;
drop policy if exists "patients_update_own" on public.patients;
drop policy if exists "patients_delete_own" on public.patients;
create policy "patients_select_own" on public.patients
  for select using (auth.uid() = user_id);
create policy "patients_insert_own" on public.patients
  for insert with check (auth.uid() = user_id);
create policy "patients_update_own" on public.patients
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "patients_delete_own" on public.patients
  for delete using (auth.uid() = user_id);

-- =====================================================================
-- 7) TABEL DOKUMENTASI PENELITIAN (khusus peran Peneliti - DESIGN.md 9.9)
-- =====================================================================
create table if not exists public.research_notes (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null references auth.users (id) on delete cascade,
  title              text not null,
  category           text not null default 'Evaluasi Segmentasi',
  summary            text not null default '',
  methodology        text not null default '',
  observation        text not null default '',
  linked_scan_id     uuid references public.scans (id) on delete set null,
  linked_sample_code text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

alter table public.research_notes enable row level security;

drop policy if exists "research_notes_select_own" on public.research_notes;
drop policy if exists "research_notes_insert_own" on public.research_notes;
drop policy if exists "research_notes_update_own" on public.research_notes;
drop policy if exists "research_notes_delete_own" on public.research_notes;
create policy "research_notes_select_own" on public.research_notes
  for select using (auth.uid() = user_id);
create policy "research_notes_insert_own" on public.research_notes
  for insert with check (auth.uid() = user_id);
create policy "research_notes_update_own" on public.research_notes
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "research_notes_delete_own" on public.research_notes
  for delete using (auth.uid() = user_id);

-- =====================================================================
-- 8) IZIN DASAR (GRANT) - wajib agar role "authenticated" bisa mengakses tabel.
--    Tanpa ini muncul error "permission denied for table ... (42501)".
-- =====================================================================
grant usage on schema public to anon, authenticated, service_role;

grant select, insert, update, delete
  on public.profiles, public.scans, public.patients, public.research_notes
  to authenticated;

grant all
  on public.profiles, public.scans, public.patients, public.research_notes
  to service_role;
