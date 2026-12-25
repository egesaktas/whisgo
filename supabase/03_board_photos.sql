create table if not exists public.board_items (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null,
  player_id uuid not null,
  cinko_key text not null default 'default',
  storage_path text not null,
  caption text,
  created_at timestamptz not null default now(),
  unique (room_id, player_id, cinko_key)
);

create index if not exists board_items_room_created_idx
  on public.board_items (room_id, created_at desc);

alter table public.board_items enable row level security;

create policy "board_items_select_room"
  on public.board_items
  for select
  using (true);

create policy "board_items_insert_own"
  on public.board_items
  for insert
  with check (auth.uid() = player_id);

insert into storage.buckets (id, name, public)
values ('photos', 'photos', false)
on conflict (id) do update set public = false;

create policy "photos_insert_own_folder"
  on storage.objects
  for insert
  with check (
    bucket_id = 'photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "photos_select_own_or_room"
  on storage.objects
  for select
  using (
    bucket_id = 'photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );