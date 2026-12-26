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
    player_id uuid not null,
    completed_at timestamptz -- Doluysa kare kapanmış demektir
);

-- Tablo daha önce eksik sütunlarla açıldıysa tamamlanır, silinmez.
alter table public.card_cells
    add column if not exists task_id uuid not null,
    add column if not exists position int not null,   -- Karttaki sırası, 0'dan başlar
    add column if not exists photo_path text,         -- Görev fotoğrafının dosya yolu
    add column if not exists swapped_at timestamptz;  -- Görevi değiştirildiyse zamanı

alter table public.card_cells
    alter column id set default gen_random_uuid();

-- Kurallar ve bağlantılar
alter table public.card_cells
    drop constraint if exists card_cells_player_id_fkey,
    drop constraint if exists card_cells_task_id_fkey,
    drop constraint if exists card_cells_position_check,
    drop constraint if exists card_cells_player_position_key,
    drop constraint if exists card_cells_player_task_key;

alter table public.card_cells
    add constraint card_cells_player_id_fkey
        foreign key (player_id) references public.players(id) on delete cascade,
    add constraint card_cells_task_id_fkey
        foreign key (task_id) references public.tasks(id),
    add constraint card_cells_position_check check (position >= 0),
    -- Aynı yerde iki kare olamaz
    add constraint card_cells_player_position_key unique (player_id, position),
    -- Aynı kartta aynı görev iki kere çıkamaz
    add constraint card_cells_player_task_key unique (player_id, task_id);

-- RLS (Row Level Security): Kim neyi görebilir, neyi değiştirebilir?
alter table public.tasks enable row level security;
alter table public.card_cells enable row level security;

-- Genel izinler. Karede sadece fotoğraf ve tamamlanma zamanı değiştirilebilir.
revoke all on public.tasks, public.card_cells from anon, authenticated;
grant select on public.tasks to authenticated;
grant select on public.card_cells to authenticated;
grant insert (player_id, task_id, position) on public.card_cells to authenticated;
grant update (photo_path, completed_at) on public.card_cells to authenticated;

-- Giriş yapan herkes görevleri okuyabilir, kimse uygulamadan değiştiremez.
drop policy if exists "tasks_select_authenticated" on public.tasks;
create policy "tasks_select_authenticated"
    on public.tasks for select
    to authenticated
    using (true);

-- Herkese açık geçici test kuralı kaldırılır.
drop policy if exists "Allow all on card_cells" on public.card_cells;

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

-- Görev değiştirme hakkı: Her oyuncu oyun boyunca 1 kez kullanabilir.
-- Sadece kendi kapanmamış karesinde çalışır, yeni görev rastgele gelir.
create or replace function public.swap_task(p_cell_id uuid)
returns public.card_cells
language plpgsql
security definer
set search_path = public
as $$
declare
    v_cell public.card_cells;
    v_player_id uuid;
    v_new_task_id uuid;
begin
    -- Kare bu oyuncunun mu? (Kilit, aynı anda iki kez kullanmayı önler.)
    select p.id into v_player_id
    from public.players p
    join public.card_cells c on c.player_id = p.id
    where c.id = p_cell_id
      and p.user_id = auth.uid()
    for update of p;

    if v_player_id is null then
        raise exception 'Bu kare senin kartında değil.';
    end if;

    if exists (
        select 1 from public.card_cells
        where player_id = v_player_id and swapped_at is not null
    ) then
        raise exception 'Görev değiştirme hakkını kullandın.';
    end if;

    if exists (
        select 1 from public.card_cells
        where id = p_cell_id and completed_at is not null
    ) then
        raise exception 'Kapanmış karenin görevi değiştirilemez.';
    end if;

    -- Kartta olmayan rastgele bir görev seç
    select t.id into v_new_task_id
    from public.tasks t
    where not exists (
        select 1 from public.card_cells c
        where c.player_id = v_player_id and c.task_id = t.id
    )
    order by random()
    limit 1;

    if v_new_task_id is null then
        raise exception 'Değiştirilecek başka görev kalmadı.';
    end if;

    update public.card_cells
    set task_id = v_new_task_id, swapped_at = now()
    where id = p_cell_id
    returning * into v_cell;

    return v_cell;
end;
$$;

revoke all on function public.swap_task(uuid) from public, anon;
grant execute on function public.swap_task(uuid) to authenticated;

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
