-- ============================================================
-- Whisgo - 01: Odalar (rooms) ve Oyuncular (players) Tabloları
-- Issue: #3
-- ============================================================

-- 1. rooms (odalar) tablosu
create table if not exists public.rooms (
    id uuid primary key default gen_random_uuid(),
    code text not null unique,
    winner_player_id uuid,
    created_at timestamptz not null default now()
);

-- 2. players (oyuncular) tablosu
create table if not exists public.players (
    id uuid primary key default gen_random_uuid(),
    room_id uuid not null references public.rooms(id) on delete cascade,
    user_id uuid not null default auth.uid(),
    name text not null,
    created_at timestamptz not null default now(),
    unique (room_id, user_id)
);

-- rooms.winner_player_id sütununu players.id'ye bağla
alter table public.rooms
    drop constraint if exists fk_rooms_winner_player;

alter table public.rooms
    add constraint fk_rooms_winner_player
    foreign key (winner_player_id)
    references public.players(id)
    on delete set null;

-- RLS (Row Level Security) Kuralları
alter table public.rooms enable row level security;
alter table public.players enable row level security;

drop policy if exists "rooms_select_authenticated" on public.rooms;
create policy "rooms_select_authenticated"
    on public.rooms for select
    to authenticated
    using (true);

drop policy if exists "rooms_insert_authenticated" on public.rooms;
create policy "rooms_insert_authenticated"
    on public.rooms for insert
    to authenticated
    with check (true);

drop policy if exists "players_select_authenticated" on public.players;
create policy "players_select_authenticated"
    on public.players for select
    to authenticated
    using (true);

drop policy if exists "players_insert_own" on public.players;
create policy "players_insert_own"
    on public.players for insert
    to authenticated
    with check (user_id = auth.uid());

drop policy if exists "players_update_own" on public.players;
create policy "players_update_own"
    on public.players for update
    to authenticated
    using (user_id = auth.uid())
    with check (user_id = auth.uid());

drop policy if exists "players_delete_own" on public.players;
create policy "players_delete_own"
    on public.players for delete
    to authenticated
    using (user_id = auth.uid());

-- Realtime Ayarı (rooms tablosu için)
do $$
begin
    if not exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'rooms'
    ) then
        alter publication supabase_realtime add table public.rooms;
    end if;
end $$;
