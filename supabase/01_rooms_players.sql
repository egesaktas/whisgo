-- ============================================
-- Whisgo - 01: Odalar (rooms) ve Oyuncular (players) Tabloları
-- Issue: #3
-- ============================================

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
    unique (room_id, user_id),
    constraint players_name_not_empty check (char_length(trim(name)) > 0)
);

-- Mevcut tabloda isim kısıtı yoksa ekle
alter table public.players
    drop constraint if exists players_name_not_empty;
alter table public.players
    add constraint players_name_not_empty
    check (char_length(trim(name)) > 0);

-- rooms.winner_player_id sütununu players.id'ye bağla
alter table public.rooms
    drop constraint if exists fk_rooms_winner_player;

alter table public.rooms
    add constraint fk_rooms_winner_player
    foreign key (winner_player_id)
    references public.players(id)
    on delete set null;

-- Yardımcı fonksiyon: Kullanıcı bu odada mı? (RLS sonsuz döngüsünü önler)
create or replace function public.is_room_member(p_room_id uuid)
returns boolean
language sql
security definer
set search_path = public
as $$
    select exists (
        select 1
        from public.players
        where room_id = p_room_id
          and user_id = auth.uid()
    );
$$;

-- Oda kodu ile güvenli katılım fonksiyonu
create or replace function public.join_room_by_code(p_code text, p_name text)
returns public.players
language plpgsql
security definer
set search_path = public
as $$
declare
    v_room_id uuid;
    v_player public.players;
begin
    if auth.uid() is null then
        raise exception 'Odaya katılmak için giriş yapmalısınız.';
    end if;

    if p_name is null or char_length(trim(p_name)) = 0 then
        raise exception 'İsim alanı boş bırakılamaz.';
    end if;

    select id into v_room_id
    from public.rooms
    where upper(trim(code)) = upper(trim(p_code));

    if v_room_id is null then
        raise exception 'Geçersiz oda kodu.';
    end if;

    insert into public.players (room_id, user_id, name)
    values (v_room_id, auth.uid(), trim(p_name))
    on conflict (room_id, user_id)
    do update set name = excluded.name
    returning * into v_player;

    return v_player;
end;
$$;

-- RLS (Row Level Security) Kuralları
alter table public.rooms enable row level security;
alter table public.players enable row level security;

-- Sadece üyesi olunan odalar görülebilir
drop policy if exists "rooms_select_authenticated" on public.rooms;
drop policy if exists "rooms_select_member" on public.rooms;
create policy "rooms_select_member"
    on public.rooms for select
    to authenticated
    using (public.is_room_member(id));

drop policy if exists "rooms_insert_authenticated" on public.rooms;
create policy "rooms_insert_authenticated"
    on public.rooms for insert
    to authenticated
    with check (true);

-- Sadece aynı odadaki oyuncular görülebilir
drop policy if exists "players_select_authenticated" on public.players;
drop policy if exists "players_select_same_room" on public.players;
create policy "players_select_same_room"
    on public.players for select
    to authenticated
    using (public.is_room_member(room_id));

-- Doğrudan insert kapatılabilir veya sadece join_room_by_code kullanılabilir;
-- kendi adına ekleme yetkisi (oda oluşturma sonrası vb.) korunur:
drop policy if exists "players_insert_own" on public.players;
create policy "players_insert_own"
    on public.players for insert
    to authenticated
    with check (user_id = auth.uid() and char_length(trim(name)) > 0);

drop policy if exists "players_update_own" on public.players;
create policy "players_update_own"
    on public.players for update
    to authenticated
    using (user_id = auth.uid())
    with check (user_id = auth.uid() and char_length(trim(name)) > 0);

drop policy if exists "players_delete_own" on public.players;
create policy "players_delete_own"
    on public.players for delete
    to authenticated
    using (user_id = auth.uid());

-- Realtime Ayarı (rooms ve players tabloları için)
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

    if not exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'players'
    ) then
        alter publication supabase_realtime add table public.players;
    end if;
end $$;
