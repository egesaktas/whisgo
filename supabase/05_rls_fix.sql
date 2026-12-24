-- ============================================
-- Whisgo - 05: RLS Sıkılaştırma ve card_cells Realtime
-- ============================================

-- 1) Geçici test politikalarını kaldır
drop policy if exists "Allow all on rooms" on public.rooms;
drop policy if exists "Allow all on players" on public.players;
drop policy if exists "Allow all on card_cells" on public.card_cells;

-- 2) rooms: yeni oda ekleme (anon & authenticated) ve sadece üyesi olunan (veya boş) odayı görme
drop policy if exists "rooms_insert_authenticated" on public.rooms;
create policy "rooms_insert_authenticated"
    on public.rooms for insert
    to anon, authenticated
    with check (true);

drop policy if exists "rooms_select_member" on public.rooms;
create policy "rooms_select_member"
    on public.rooms for select
    to authenticated
    using (
        public.is_room_member(id)
        or not exists (select 1 from public.players p where p.room_id = rooms.id)
    );

-- 3) players: kendi adına ekleme ve kendi satırını / aynı odadakileri görme
drop policy if exists "players_insert_own" on public.players;
create policy "players_insert_own"
    on public.players for insert
    to anon, authenticated
    with check (
        (user_id = auth.uid() or auth.uid() is null)
        and char_length(trim(name)) > 0
    );

drop policy if exists "players_select_same_room" on public.players;
create policy "players_select_same_room"
    on public.players for select
    to authenticated
    using (
        user_id = auth.uid()
        or public.is_room_member(room_id)
    );

-- 4) card_cells: sadece aynı odadakiler görsün, herkes sadece kendi hücresini ekleyip güncellesin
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

-- 5) card_cells tablosunu Realtime yayınına ekle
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
