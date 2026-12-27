import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import 'session.dart';

/// Odadaki başka bir oyuncunun onay bekleyen fotoğrafı.
class PendingPhoto {
  const PendingPhoto({
    required this.cellId,
    required this.photoPath,
    required this.playerId,
    required this.playerName,
  });

  final String cellId;
  final String photoPath;
  final String playerId;
  final String playerName;

  // Dosya yolu her yüklemede değişir. Böylece reddedilen kareye yeniden
  // fotoğraf yüklenince o da yeni sayılır.
  String get key => '$cellId/$photoPath';
}

/// Onay bekleyen fotoğrafları takip eder. Uygulama açık olduğu sürece çalışır,
/// oyuncunun hangi sekmede olduğu fark etmez.
///
/// Canlı bağlantı telefonda kopabildiği için (ekran kapanması, internet geçişi)
/// ayrıca birkaç saniyede bir kontrol eder.
class PhotoApprovals with WidgetsBindingObserver {
  PhotoApprovals({required this.onNewPhotos});

  final void Function(List<PendingPhoto> photos) onNewPhotos;

  /// Şu an onay bekleyen bütün fotoğraflar.
  final ValueNotifier<List<PendingPhoto>> pending = ValueNotifier(const []);

  static const Duration _interval = Duration(seconds: 8);

  final Set<String> _notified = {}; // Bildirimi gösterilmiş fotoğraflar
  RealtimeChannel? _channel;
  Timer? _timer;
  String? _playerId;
  bool _checking = false;
  bool _checkAgain = false;
  bool _disposed = false;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    Session.current.addListener(_onSessionChanged);
    _timer = Timer.periodic(_interval, (_) => check());
    _onSessionChanged();
  }

  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    Session.current.removeListener(_onSessionChanged);
    _timer?.cancel();
    _closeChannel();
    pending.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Uygulamaya geri dönülünce beklemeden bak.
    if (state == AppLifecycleState.resumed) check();
  }

  void _onSessionChanged() {
    final session = Session.current.value;
    if (session?.playerId == _playerId) return;

    _playerId = session?.playerId;
    _closeChannel();
    _notified.clear();
    pending.value = const [];
    if (session == null) return;

    _channel = Supabase.instance.client
        .channel('approvals-${session.playerId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'card_cells',
          callback: (_) => check(),
        )
        .subscribe();
    check();
  }

  void _closeChannel() {
    final channel = _channel;
    _channel = null;
    if (channel != null) Supabase.instance.client.removeChannel(channel);
  }

  /// Onay bekleyenleri Supabase'den alır, yenileri haber verir.
  Future<void> check() async {
    final session = Session.current.value;
    if (_disposed || session == null) return;
    if (_checking) {
      _checkAgain = true;
      return;
    }

    _checking = true;
    try {
      final photos = await _fetch(session);
      // Beklerken oda değiştiyse eski sonucu kullanma.
      if (_disposed || session.playerId != _playerId) return;

      pending.value = photos;
      final fresh = [
        for (final photo in photos)
          if (_notified.add(photo.key)) photo,
      ];
      if (fresh.isNotEmpty) onNewPhotos(fresh);
    } catch (e) {
      // İnternet anlık gittiyse sorun değil, birazdan tekrar bakılır.
      debugPrint('Onay bekleyenler alınamadı: $e');
    } finally {
      _checking = false;
    }

    if (_checkAgain) {
      _checkAgain = false;
      await check();
    }
  }

  Future<List<PendingPhoto>> _fetch(ActiveSession session) async {
    final supabase = Supabase.instance.client;
    final players = await supabase
        .from('players')
        .select('id, name')
        .eq('room_id', session.roomId)
        .neq('id', session.playerId);

    final names = <String, String>{
      for (final player in players)
        player['id'] as String: (player['name'] as String?) ?? 'Oyuncu',
    };
    if (names.isEmpty) return const [];

    final cells = await supabase
        .from('card_cells')
        .select('id, player_id, photo_path')
        .inFilter('player_id', names.keys.toList())
        .eq('verification_status', 'pending')
        .order('completed_at', ascending: true);

    return [
      for (final cell in cells)
        if (cell['photo_path'] != null)
          PendingPhoto(
            cellId: cell['id'] as String,
            photoPath: cell['photo_path'] as String,
            playerId: cell['player_id'] as String,
            playerName: names[cell['player_id']] ?? 'Oyuncu',
          ),
    ];
  }
}
