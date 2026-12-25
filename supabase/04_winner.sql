-- 04_winner.sql
-- Kartını ilk bitiren oyuncuyu rooms.winner_player_id alanına yazar.
-- winner_player_id IS NULL şartı sayesinde tek bir kazanan belirlenir ve sonradan değişmez.

create or replace function public.check_and_set_winner()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room_id uuid;
  v_total_cells int;
  v_remaining_cells int;
begin
  -- Sadece kare kapatıldığında (completed_at dolduğunda) çalış
  if new.completed_at is null then
    return new;
  end if;

  -- Oyuncunun hangi odada olduğunu bul
  select room_id into v_room_id
  from public.players
  where id = new.player_id;

  if v_room_id is null then
    return new;
  end if;

  -- Toplam ve henüz kapanmamış kare sayısını kontrol et
  select
    count(*),
    count(*) filter (where completed_at is null)
  into v_total_cells, v_remaining_cells
  from public.card_cells
  where player_id = new.player_id;

  -- En az 1 kare varsa ve kapanmamış kare kalmadıysa kazananı kilitle
  if v_total_cells > 0 and v_remaining_cells = 0 then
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
after insert or update of completed_at on public.card_cells
for each row
execute function public.check_and_set_winner();
