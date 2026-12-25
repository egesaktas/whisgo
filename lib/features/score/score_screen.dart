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

      final playerList = (players as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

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
      appBar: AppBar(title: const Text('Whisgo - Puan Durumu')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
                  ? Center(child: Text(_errorMessage!))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Oda Kodu',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  roomCode,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (winner != null) ...[
                          const SizedBox(height: 12),
                          Card(
                            color: Colors.amber.shade100,
                            child: ListTile(
                              leading: const Icon(
                                Icons.emoji_events,
                                color: Colors.amber,
                                size: 32,
                              ),
                              title: const Text(
                                'Kazanan',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '${winner.playerName} (${winner.completedCount}/${winner.totalCount})',
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Text(
                          'Oyuncular',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: _scores.isEmpty
                              ? const Center(
                                  child: Text('Bu odada henüz oyuncu yok.'),
                                )
                              : ListView.separated(
                                  itemCount: _scores.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final entry = _scores[index];
                                    final isWinner =
                                        entry.playerId == _winnerPlayerId;
                                    final progress = entry.totalCount == 0
                                        ? 0.0
                                        : entry.completedCount /
                                            entry.totalCount;

                                    return Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Row(
                                                  children: [
                                                    Text(
                                                      entry.playerName,
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    if (isWinner) ...[
                                                      const SizedBox(width: 6),
                                                      const Icon(
                                                        Icons.emoji_events,
                                                        size: 18,
                                                        color: Colors.amber,
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                Text(
                                                  '${entry.completedCount} / ${entry.totalCount}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            LinearProgressIndicator(
                                              value: progress,
                                            ),
                                          ],
                                        ),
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
