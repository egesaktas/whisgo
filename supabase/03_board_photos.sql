create table if not exists public.board_photos (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null,
  player_id uuid not null,
  cell_key text,
  storage_path text not null,
  caption text,
  created_at timestamptz not null default now()
);

create index if not exists board_photos_room_created_idx
  on public.board_photos (room_id, created_at desc);

alter table public.board_photos enable row level security;

create policy "board_photos_select_room"
  on public.board_photos
  for select
  using (true);

create policy "board_photos_insert_own"
  on public.board_photos
  for insert
  with check (true);