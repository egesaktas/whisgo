import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ActiveSession {
  final String roomId;
  final String roomCode;
  final String playerId;
  final String playerName;

  const ActiveSession({
    required this.roomId,
    required this.roomCode,
    required this.playerId,
    required this.playerName,
  });
}

/// Tüm ekranların aktif oda ve oyuncu bilgisini okuyabileceği tek kaynak.
class Session {
  Session._();

  static final ValueNotifier<ActiveSession?> current =
      ValueNotifier<ActiveSession?>(null);

  static String? get roomId => current.value?.roomId;
  static String? get roomCode => current.value?.roomCode;
  static String? get playerId => current.value?.playerId;
  static String? get playerName => current.value?.playerName;

  static void setSession({
    required String roomId,
    required String roomCode,
    required String playerId,
    required String playerName,
  }) {
    current.value = ActiveSession(
      roomId: roomId,
      roomCode: roomCode,
      playerId: playerId,
      playerName: playerName,
    );
  }

  /// Uygulama yeniden açıldığında kullanıcının son odasını Supabase'den geri yükler.
  static Future<bool> restoreFromSupabase() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return false;

      final player = await supabase
          .from('players')
          .select('id, name, room_id, rooms!players_room_id_fkey(code)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (player == null) return false;

      final roomData = player['rooms'] as Map<String, dynamic>?;
      final code = roomData?['code'] as String?;
      if (code == null) return false;

      setSession(
        roomId: player['room_id'] as String,
        roomCode: code,
        playerId: player['id'] as String,
        playerName: (player['name'] as String?) ?? 'Oyuncu',
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static void clear() {
    current.value = null;
  }
}
