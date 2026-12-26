-- Vision Board items tablosu ve güvenlik (RLS) ayarları
CREATE TABLE IF NOT EXISTS public.board_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id uuid NOT NULL,
  player_id uuid NOT NULL,
  storage_path text NOT NULL,
  caption text,
  cinko_key text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Tablo önceden oluşturulmuşsa eksik sütunu ekle
ALTER TABLE public.board_items
  ADD COLUMN IF NOT EXISTS cinko_key text;

-- GRANT izinleri
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.board_items TO anon, authenticated;

-- Realtime yayınına ekle
ALTER PUBLICATION supabase_realtime ADD TABLE public.board_items;

-- RLS (Row-Level Security) aktif et
ALTER TABLE public.board_items ENABLE ROW LEVEL SECURITY;

-- Eski açık politikaları temizle (varsa)
DROP POLICY IF EXISTS "board_items_select_room" ON public.board_items;
DROP POLICY IF EXISTS "board_items_select_all" ON public.board_items;
DROP POLICY IF EXISTS "board_items_insert_all" ON public.board_items;
DROP POLICY IF EXISTS "board_items_select_own" ON public.board_items;
DROP POLICY IF EXISTS "board_items_insert_own" ON public.board_items;
DROP POLICY IF EXISTS "board_items_update_own" ON public.board_items;
DROP POLICY IF EXISTS "board_items_delete_own" ON public.board_items;

-- Sadece sahibi kendi board kayıtlarını görebilsin, ekleyebilsin, güncelleyebilsin ve silebilsin
CREATE POLICY "board_items_select_own"
  ON public.board_items
  FOR SELECT
  USING (auth.uid() = player_id);

CREATE POLICY "board_items_insert_own"
  ON public.board_items
  FOR INSERT
  WITH CHECK (auth.uid() = player_id);

CREATE POLICY "board_items_update_own"
  ON public.board_items
  FOR UPDATE
  USING (auth.uid() = player_id)
  WITH CHECK (auth.uid() = player_id);

CREATE POLICY "board_items_delete_own"
  ON public.board_items
  FOR DELETE
  USING (auth.uid() = player_id);

