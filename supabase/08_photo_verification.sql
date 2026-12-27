-- ============================================
-- Whisgo - 08: Fotoğraf onayı
-- Yüklenen fotoğrafı odadaki başka bir oyuncu onaylar ya da reddeder.
-- Kare ancak onaylanınca sayılır, kazanan da buna göre belirlenir.
-- Tekrar çalıştırılabilir, var olan verileri silmez.
-- ============================================

-- 1) Onay sütunları (daha önce eklendiyse dokunmaz)
alter table public.card_cells
    add column if not exists verification_status text default 'none', -- none, pending, approved, rejected
    add column if not exists verified_by uuid,                        -- Onaylayan oyuncu (players.id)
    add column if not exists verified_at timestamptz;

-- Oyuncu kendi karesini "onay bekliyor" yapabilsin
grant update (verification_status, verified_by, verified_at)
    on public.card_cells to authenticated;

-- 2) Onaylama ve reddetme. Kuralları veritabanı kontrol eder:
--    aynı odada olmalı, kendi fotoğrafı olmamalı, fotoğraf onay bekliyor olmalı.
create or replace function public.verify_cell(p_cell_id uuid, p_approved boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
    v_owner_id uuid;
    v_room_id uuid;
    v_my_id uuid;
begin
    select p.id, p.room_id into v_owner_id, v_room_id
    from public.card_cells c
    join public.players p on p.id = c.player_id
    where c.id = p_cell_id;

    select id into v_my_id
    from public.players
    where room_id = v_room_id and user_id = auth.uid();

    if v_my_id is null then
        raise exception 'Bu oyuncuyla aynı odada değilsin.';
    end if;

    if v_my_id = v_owner_id then
        raise exception 'Kendi fotoğrafını onaylayamazsın.';
    end if;

    -- Reddedilen kare yeniden açılır, oyuncu tekrar fotoğraf yükleyebilir.
    update public.card_cells
    set verification_status = case when p_approved then 'approved' else 'rejected' end,
        verified_by = v_my_id,
        verified_at = now(),
        photo_path = case when p_approved then photo_path else null end,
        completed_at = case when p_approved then completed_at else null end
    where id = p_cell_id
      and verification_status = 'pending';

    if not found then
        raise exception 'Bu fotoğraf zaten değerlendirilmiş.';
    end if;
end;
$$;

revoke all on function public.verify_cell(uuid, boolean) from public, anon;
grant execute on function public.verify_cell(uuid, boolean) to authenticated;

-- 3) Aynı odadakiler birbirinin görev fotoğraflarını görebilsin.
--    Dosya yolu: {user_id}/tasks/{room_id}/... Vision board fotoğrafları kişiye özel kalır.
drop policy if exists "photos_select_room_tasks" on storage.objects;
create policy "photos_select_room_tasks"
    on storage.objects for select
    to authenticated
    using (
        bucket_id = 'photos'
        and (storage.foldername(name))[2] = 'tasks'
        and (storage.foldername(name))[3] in (
            select p.room_id::text
            from public.players p
            where p.user_id = auth.uid()
        )
    );

-- 4) Kazanan: Kartındaki bütün kareler onaylanan ilk oyuncu.
--    'none', onay özelliğinden önce kapanan karelerdir, onlar da sayılır.
create or replace function public.check_and_set_winner()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
    v_room_id uuid;
    v_total_cells int;
    v_counted_cells int;
begin
    if new.completed_at is null then
        return new;
    end if;

    select room_id into v_room_id
    from public.players
    where id = new.player_id;

    if v_room_id is null then
        return new;
    end if;

    select
        count(*),
        count(*) filter (
            where completed_at is not null
              and coalesce(verification_status, 'none') in ('approved', 'none')
        )
    into v_total_cells, v_counted_cells
    from public.card_cells
    where player_id = new.player_id;

    if v_total_cells > 0 and v_counted_cells = v_total_cells then
        update public.rooms
        set winner_player_id = new.player_id
        where id = v_room_id
          and winner_player_id is null;
    end if;

    return new;
end;
$$;

drop trigger if exists trg_check_and_set_winner on public.card_cells;
create trigger trg_check_and_set_winner
after insert or update of completed_at, verification_status on public.card_cells
for each row
execute function public.check_and_set_winner();
