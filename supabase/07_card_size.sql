-- ============================================
-- Whisgo - 07: Kart boyutu (rooms.card_size)
-- Odayı kuran seçer, odadaki herkes aynı boyda oynar: 3x3, 4x4 ya da 5x5.
-- ============================================

alter table public.rooms
    add column if not exists card_size int not null default 4;

alter table public.rooms
    drop constraint if exists rooms_card_size_check;

alter table public.rooms
    add constraint rooms_card_size_check check (card_size in (3, 4, 5));
