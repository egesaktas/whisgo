import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import '../../core/session.dart';

class ScoreEntry {
  final String playerId;
  final String playerName;
  final int completedCount;
  final int totalCount;

  const ScoreEntry({
    required this.playerId,
    required this.playerName,
    required this.completedCount,
    required this.totalCount,
  });
}

class ScoreScreen extends StatefulWidget {
  const ScoreScreen({super.key});

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen> {
  static const Color _bgDark = Color(0xFF140D10);
  static const Color _surfaceCard = Color(0xFF1E1318);
  static const Color _burgundy = Color(0xFF7A1C2E);
  static const Color _burgundyBorder = Color(0xFF9E2A40);
  static const Color _gold = Color(0xFFE5B85B);
  static const Color _pineGreen = Color(0xFF2E6F52);
  static const Color _textPrimary = Color(0xFFF6EFEA);
  static const Color _textMuted = Color(0xFFCBB8BE);

  SupabaseClient get _supabase => Supabase.instance.client;

  RealtimeChannel? _channel;
  List<ScoreEntry> _scores = [];
  String? _winnerPlayerId;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadScores();
    _subscribeRealtime();
  }

  @override
  void dispose() {
    if (_channel != null) {
      _supabase.removeChannel(_channel!);
    }
    super.dispose();
  }

  Future<void> _loadScores() async {
    final roomId = Session.roomId;
    if (roomId == null) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Aktif bir oda bulunamadı.';
      });
      return;
    }

    try {
      // 1) Oda bilgisini (kazananı) çek
      final room = await _supabase
          .from('rooms')
          .select('winner_player_id')
          .eq('id', roomId)
          .single();

      // 2) Odadaki oyuncuları çek
      final players = await _supabase
          .from('players')
          .select('id, name')
          .eq('room_id', roomId);

      final playerList = (players as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final playerIds = playerList.map((p) => p['id'] as String).toList();

      // 3) Bu oyuncuların card_cells kayıtlarını çek
      final Map<String, int> totalMap = {};
      final Map<String, int> completedMap = {};

      if (playerIds.isNotEmpty) {
        final cells = await _supabase
            .from('card_cells')
            .select('player_id, completed_at')
            .inFilter('player_id', playerIds);

        for (final raw in (cells as List)) {
          final cell = Map<String, dynamic>.from(raw as Map);

          final pid = cell['player_id'] as String;
          totalMap[pid] = (totalMap[pid] ?? 0) + 1;
          if (cell['completed_at'] != null) {
            completedMap[pid] = (completedMap[pid] ?? 0) + 1;
          }
        }
      }

      final entries = playerList.map((p) {
        final pid = p['id'] as String;
        return ScoreEntry(
          playerId: pid,
          playerName: (p['name'] as String?) ?? 'Oyuncu',
          completedCount: completedMap[pid] ?? 0,
          totalCount: totalMap[pid] ?? 0,
        );
      }).toList()
        ..sort((a, b) => b.completedCount.compareTo(a.completedCount));

      if (!mounted) return;
      setState(() {
        _winnerPlayerId = room['winner_player_id'] as String?;
        _scores = entries;
        _isLoading = false;
        _errorMessage = null;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Puanlar yüklenemedi: ${e.message}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'İnternet bağlantını kontrol edip tekrar dene.';
      });
    }
  }

  /// card_cells, players ve rooms tablolarındaki değişiklikleri canlı dinler
  void _subscribeRealtime() {
    final roomId = Session.roomId;
    if (roomId == null) return;

    _channel = _supabase
        .channel('score-room-$roomId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'card_cells',
          callback: (_) => _loadScores(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'players',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => _loadScores(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'rooms',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: roomId,
          ),
          callback: (_) => _loadScores(),
        )
        .subscribe();
  }

  @override
  Widget build(BuildContext context) {
    final roomCode = Session.roomCode ?? '------';
    final winner = _winnerPlayerId == null
        ? null
        : _scores.where((s) => s.playerId == _winnerPlayerId).firstOrNull;

    return Scaffold(
      backgroundColor: _bgDark,
      appBar: AppBar(
        backgroundColor: _surfaceCard,
        foregroundColor: _textPrimary,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, size: 18, color: _gold),
            SizedBox(width: 8),
            Text(
              'Whisgo - Puan Durumu',
              style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.4),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _burgundyBorder.withValues(alpha: 0.5)),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: _gold),
                )
              : _errorMessage != null
                  ? Center(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: _surfaceCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _burgundyBorder),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: _textPrimary),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: _surfaceCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _burgundyBorder.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Oda Kodu',
                                style: TextStyle(
                                  color: _textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _burgundy.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _gold.withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Text(
                                  roomCode,
                                  style: const TextStyle(
                                    color: _gold,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (winner != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  _burgundy.withValues(alpha: 0.75),
                                  _surfaceCard,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _gold, width: 1.4),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _gold.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _gold.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.emoji_events,
                                    color: _gold,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'KAZANAN',
                                        style: TextStyle(
                                          color: _gold,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        winner.playerName,
                                        style: const TextStyle(
                                          color: _textPrimary,
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${winner.completedCount}/${winner.totalCount} görev tamamlandı',
                                        style: const TextStyle(
                                          color: _textMuted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        const Text(
                          'Oyuncular',
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: _scores.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Bu odada henüz oyuncu yok.',
                                    style: TextStyle(color: _textMuted),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: _scores.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final entry = _scores[index];
                                    final isWinner =
                                        entry.playerId == _winnerPlayerId;
                                    final progress = entry.totalCount == 0
                                        ? 0.0
                                        : entry.completedCount /
                                            entry.totalCount;

                                    return Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: _surfaceCard,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isWinner
                                              ? _gold
                                              : _burgundyBorder.withValues(
                                                  alpha: 0.45,
                                                ),
                                          width: isWinner ? 1.4 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    '#${index + 1}',
                                                    style: TextStyle(
                                                      color: isWinner
                                                          ? _gold
                                                          : _textMuted,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    entry.playerName,
                                                    style: const TextStyle(
                                                      color: _textPrimary,
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                  if (isWinner) ...[
                                                    const SizedBox(width: 6),
                                                    const Icon(
                                                      Icons.emoji_events,
                                                      size: 18,
                                                      color: _gold,
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              Text(
                                                '${entry.completedCount} / ${entry.totalCount}',
                                                style: TextStyle(
                                                  color: isWinner
                                                      ? _gold
                                                      : _textPrimary,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            child: LinearProgressIndicator(
                                              value: progress,
                                              minHeight: 7,
                                              backgroundColor: _bgDark,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                isWinner ? _gold : _pineGreen,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}