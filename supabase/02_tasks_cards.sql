-- ============================================
-- Whisgo - 02: Görevler (tasks) ve Kart kareleri (card_cells)
-- Issue: #6
-- Önce 01_rooms_players.sql, sonra bu dosya, en son tasks_seed.sql çalıştırılır.
-- ============================================

-- 1. tasks: Görev havuzu. Kartlardaki görevler buradan seçilir.
create table if not exists public.tasks (
    id uuid primary key default gen_random_uuid(),
    title text not null
);

-- 2. card_cells: Oyuncuların kartlarındaki kareler. Her satır tek bir karedir.
create table if not exists public.card_cells (
    id uuid primary key default gen_random_uuid(),
    player_id uuid not null references public.players(id) on delete cascade,
    task_id uuid not null references public.tasks(id),
    position int not null check (position >= 0), -- Karttaki sırası, 0'dan başlar
    photo_path text,                             -- Görev fotoğrafının dosya yolu
    completed_at timestamptz,                    -- Doluysa kare kapanmış demektir
    unique (player_id, position), -- Aynı yerde iki kare olamaz
    unique (player_id, task_id)   -- Aynı kartta aynı görev iki kere çıkamaz
);

-- RLS (Row Level Security): Kim neyi görebilir, neyi değiştirebilir?
alter table public.tasks enable row level security;
alter table public.card_cells enable row level security;

-- Genel izinler. Karede sadece fotoğraf ve tamamlanma zamanı değiştirilebilir.
revoke all on public.tasks, public.card_cells from anon, authenticated;
grant select on public.tasks to authenticated;
grant select, insert on public.card_cells to authenticated;
grant update (photo_path, completed_at) on public.card_cells to authenticated;

-- Giriş yapan herkes görevleri okuyabilir, kimse uygulamadan değiştiremez.
drop policy if exists "tasks_select_authenticated" on public.tasks;
create policy "tasks_select_authenticated"
    on public.tasks for select
    to authenticated
    using (true);

-- Aynı odadaki oyuncular birbirinin karelerini görebilir (puan ekranı için).
drop policy if exists "card_cells_select_same_room" on public.card_cells;
create policy "card_cells_select_same_room"
    on public.card_cells for select
    to authenticated
    using (
        exists (
            select 1 from public.players p
            where p.id = card_cells.player_id
              and public.is_room_member(p.room_id)
        )
    );

-- Oyuncu sadece kendi kartını oluşturabilir.
drop policy if exists "card_cells_insert_own" on public.card_cells;
create policy "card_cells_insert_own"
    on public.card_cells for insert
    to authenticated
    with check (
        exists (
            select 1 from public.players p
            where p.id = card_cells.player_id
              and p.user_id = auth.uid()
        )
    );

-- Oyuncu sadece kendi karesini kapatabilir.
drop policy if exists "card_cells_update_own" on public.card_cells;
create policy "card_cells_update_own"
    on public.card_cells for update
    to authenticated
    using (
        exists (
            select 1 from public.players p
            where p.id = card_cells.player_id
              and p.user_id = auth.uid()
        )
    )
    with check (
        exists (
            select 1 from public.players p
            where p.id = card_cells.player_id
              and p.user_id = auth.uid()
        )
    );

-- Realtime: Puan ekranı karelerdeki değişiklikleri canlı dinler.
do $$
begin
    if not exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'card_cells'
    ) then
        alter publication supabase_realtime add table public.card_cells;
    end if;
end $$;
