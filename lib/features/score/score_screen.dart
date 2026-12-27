import '../../core/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import '../../core/session.dart';
import '../card/card_screen.dart';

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

  // Aynı kare için birden fazla bildirim çıkmaması için tutulur.
  final Set<String> _notifiedPendingCellIds = {};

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
      final room = await _supabase
          .from('rooms')
          .select('winner_player_id')
          .eq('id', roomId)
          .single();

      final players = await _supabase
          .from('players')
          .select('id, name')
          .eq('room_id', roomId);

      final playerList = (players as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final playerIds = playerList.map((p) => p['id'] as String).toList();

      final Map<String, int> totalMap = {};
      final Map<String, int> completedMap = {};

      if (playerIds.isNotEmpty) {
        final cells = await _supabase
            .from('card_cells')
            .select('player_id, completed_at, verification_status')
            .inFilter('player_id', playerIds);

        for (final raw in (cells as List)) {
          final cell = Map<String, dynamic>.from(raw as Map);

          final pid = cell['player_id'] as String;
          totalMap[pid] = (totalMap[pid] ?? 0) + 1;
          final status = (cell['verification_status'] as String?) ?? 'none';
          final isCounted = cell['completed_at'] != null &&
              (status == 'approved' || status == 'none');
          if (isCounted) {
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

  void _handleCardCellChange(PostgresChangePayload payload) {
    debugPrint('REALTIME EVENT: ${payload.newRecord}');
    debugPrint('ME: ${Session.playerId}, SCORES: ${_scores.map((e) => e.playerId).toList()}');

    _loadScores();

    final record = payload.newRecord;
    if (record.isEmpty) return;

    final status = record['verification_status'] as String?;
    final cellId = record['id'] as String?;
    final uploaderId = record['player_id'] as String?;

    if (status != 'pending' || cellId == null || uploaderId == null) return;
    if (uploaderId == Session.playerId) return; // Kendi fotoğrafımıza bildirim çıkmasın
    if (_notifiedPendingCellIds.contains(cellId)) return;

    // Bu oyuncu odamızda mı kontrol et
    final entry = _scores.where((s) => s.playerId == uploaderId).firstOrNull;
    if (entry == null) return;

    _notifiedPendingCellIds.add(cellId);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: WhisgoColors.surface,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text(
            '${entry.playerName} yeni bir fotoğraf yükledi!',
            style: const TextStyle(color: WhisgoColors.text),
          ),
          action: SnackBarAction(
            label: 'İncele',
            textColor: WhisgoColors.accent,
            onPressed: () {
              if (!mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CardScreen(
                    viewPlayerId: entry.playerId,
                    viewPlayerName: entry.playerName,
                  ),
                ),
              );
            },
          ),
        ),
      );
  }

  void _subscribeRealtime() {
    final roomId = Session.roomId;
    if (roomId == null) return;

    _channel = _supabase
        .channel('score-room-$roomId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'card_cells',
          callback: _handleCardCellChange,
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
      backgroundColor: WhisgoColors.background,
      appBar: AppBar(
        backgroundColor: WhisgoColors.surface,
        foregroundColor: WhisgoColors.text,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, size: 18, color: WhisgoColors.accent),
            SizedBox(width: 8),
            Text(
              'Whisgo - Puan Durumu',
              style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.4),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: WhisgoColors.primary.withValues(alpha: 0.5),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: WhisgoColors.accent),
                )
              : _errorMessage != null
                  ? Center(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: WhisgoColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: WhisgoColors.primary),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: WhisgoColors.text),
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
                            color: WhisgoColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: WhisgoColors.primary.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Oda Kodu',
                                style: TextStyle(
                                  color: WhisgoColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: WhisgoColors.primary
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: WhisgoColors.accent
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Text(
                                  roomCode,
                                  style: const TextStyle(
                                    color: WhisgoColors.accent,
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
                                  WhisgoColors.primary.withValues(alpha: 0.75),
                                  WhisgoColors.surface,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: WhisgoColors.accent,
                                width: 1.4,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: WhisgoColors.accent
                                        .withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: WhisgoColors.accent
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.emoji_events,
                                    color: WhisgoColors.accent,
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
                                          color: WhisgoColors.accent,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        winner.playerName,
                                        style: const TextStyle(
                                          color: WhisgoColors.text,
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${winner.completedCount}/${winner.totalCount} görev tamamlandı',
                                        style: const TextStyle(
                                          color: WhisgoColors.muted,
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
                          'Oyuncular (Kartını görmek için tıkla)',
                          style: TextStyle(
                            color: WhisgoColors.text,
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
                                    style: TextStyle(color: WhisgoColors.muted),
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

                                    return Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => CardScreen(
                                                viewPlayerId: entry.playerId,
                                                viewPlayerName:
                                                    entry.playerName,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: WhisgoColors.surface,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: isWinner
                                                  ? WhisgoColors.accent
                                                  : WhisgoColors.primary
                                                      .withValues(alpha: 0.45),
                                              width: isWinner ? 1.4 : 1,
                                            ),
                                          ),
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
                                                        '#${index + 1}',
                                                        style: TextStyle(
                                                          color: isWinner
                                                              ? WhisgoColors
                                                                  .accent
                                                              : WhisgoColors
                                                                  .muted,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        entry.playerName,
                                                        style: const TextStyle(
                                                          color:
                                                              WhisgoColors.text,
                                                          fontSize: 16,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      if (isWinner) ...[
                                                        const SizedBox(
                                                            width: 6),
                                                        const Icon(
                                                          Icons.emoji_events,
                                                          size: 18,
                                                          color: WhisgoColors
                                                              .accent,
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  Text(
                                                    '${entry.completedCount} / ${entry.totalCount}',
                                                    style: TextStyle(
                                                      color: isWinner
                                                          ? WhisgoColors.accent
                                                          : WhisgoColors.text,
                                                      fontWeight:
                                                          FontWeight.bold,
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
                                                  backgroundColor:
                                                      WhisgoColors.surface,
                                                  valueColor:
                                                      const AlwaysStoppedAnimation<
                                                          Color>(
                                                    WhisgoColors.accent,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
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
