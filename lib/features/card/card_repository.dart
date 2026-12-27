import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import 'card_cell.dart';
import 'card_tasks.dart';

/// Kartla ilgili bütün Supabase işlemleri burada.
class CardRepository {
  SupabaseClient get _supabase => Supabase.instance.client;

  /// Odanın kart boyutunu getirir: 3, 4 ya da 5. Odayı kuran seçer.
  Future<int> fetchCardSize(String roomId) async {
    final room = await _supabase
        .from('rooms')
        .select('card_size')
        .eq('id', roomId)
        .single();
    return room['card_size'] as int;
  }

  /// Kartını ilk bitiren oyuncunun id'sini getirir. Kazanan yoksa null döner.
  Future<String?> fetchWinnerId(String roomId) async {
    final room = await _supabase
        .from('rooms')
        .select('winner_player_id')
        .eq('id', roomId)
        .single();
    return room['winner_player_id'] as String?;
  }

  /// Oyuncunun kartını getirir. Kartı yoksa bir kere oluşturup kaydeder.
  Future<List<CardCell>> loadOrCreateCard(String playerId, int gridSize) async {
    final existing = await _fetchCard(playerId);
    if (existing.isNotEmpty) return existing;

    final tasks = await _supabase.from('tasks').select('id');
    final picked = pickRandomTasks(tasks, gridSize);
    if (picked.length < gridSize * gridSize) {
      throw StateError('Görev havuzunda yeterince görev yok.');
    }

    try {
      await _supabase.from('card_cells').insert([
        for (var i = 0; i < picked.length; i++)
          {'player_id': playerId, 'task_id': picked[i]['id'], 'position': i},
      ]);
    } on PostgrestException catch (e) {
      // 23505: Kart aynı anda başka bir yerden oluşturulmuş, onu kullanırız.
      if (e.code != '23505') rethrow;
    }

    return _fetchCard(playerId);
  }

  /// Belirli bir oyuncunun kartını sadece görüntülemek (read-only) için getirir.
  Future<List<CardCell>> fetchPlayerCard(String playerId) => _fetchCard(playerId);

  Future<List<CardCell>> _fetchCard(String playerId) async {
    final rows = await _supabase
        .from('card_cells')
        .select(
          'id, position, photo_path, completed_at, swapped_at, '
          'verification_status, verified_by, verified_at, tasks(title)',
        )
        .eq('player_id', playerId)
        .order('position', ascending: true);

    return [for (final row in rows) CardCell.fromMap(row)];
  }

  /// Fotoğrafı yüklenen kareyi onay bekliyor ('pending') olarak işaretler.
  Future<void> completeCell(String cellId, String photoPath) async {
    // select().single(): Kare bulunamazsa sessizce geçmek yerine hata verir.
    await _supabase
        .from('card_cells')
        .update({
          'photo_path': photoPath,
          'completed_at': DateTime.now().toUtc().toIso8601String(),
          'verification_status': 'pending',
          'verified_by': null,
          'verified_at': null,
        })
        .eq('id', cellId)
        .select('id')
        .single();
  }

  /// Diğer oyuncunun yüklediği fotoğrafı onaylar veya reddeder.
  Future<void> verifyCell({
    required String cellId,
    required String verifierPlayerId,
    required bool approved,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final updates = approved
        ? {
            'verification_status': 'approved',
            'verified_by': verifierPlayerId,
            'verified_at': now,
          }
        : {
            'verification_status': 'rejected',
            'verified_by': verifierPlayerId,
            'verified_at': now,
            'photo_path': null,
            'completed_at': null,
          };

    await _supabase
        .from('card_cells')
        .update(updates)
        .eq('id', cellId)
        .select('id')
        .single();
  }

  /// Karenin görevini rastgele başka bir görevle değiştirir (oyunda 1 hak).
  Future<void> swapTask(String cellId) async {
    await _supabase.rpc('swap_task', params: {'p_cell_id': cellId});
  }
}
