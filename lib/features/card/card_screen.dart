import '../board/board_screen.dart';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/whisgo_components.dart';
import 'card_cell.dart';
import 'card_repository.dart';
import 'cinko.dart';
import 'cinko_celebration.dart';
import 'task_detail_sheet.dart';

class CardScreen extends StatefulWidget {
  const CardScreen({super.key});

  @override
  State<CardScreen> createState() => _CardScreenState();
}

class _CardScreenState extends State<CardScreen> {
  final CardRepository _repository = CardRepository();

  List<CardCell> _cells = [];
  bool _loading = true;
  String? _message; // Kart gösterilemiyorsa nedeni
  bool _canRetry = false;

  // Kutlaması yapılmış çinkolar. Aynı çinko ikinci kez kutlanmaz.
  final Set<String> _celebratedCinkos = {};

  // Kayıtlı kartın boyutu, kare sayısından bulunur (16 kare = 4x4).
  int get _cardSize => sqrt(_cells.length).round();

  Set<String> get _cinkos => findCinkos({
    for (final cell in _cells)
      if (cell.isCompleted) cell.position,
  }, _cardSize);

  @override
  void initState() {
    super.initState();
    _loadCard();
  }

  /// Kartı Supabase'den getirir. Başarılı olursa true döndürür.
  Future<bool> _fetchCells() async {
    final roomId = Session.roomId;
    final playerId = Session.playerId;
    if (roomId == null || playerId == null) {
      setState(() {
        _loading = false;
        _canRetry = false;
        _message = 'Kartını görmek için önce Oda sekmesinden bir odaya gir.';
      });
      return false;
    }

    try {
      final gridSize = await _repository.fetchCardSize(roomId);
      final cells = await _repository.loadOrCreateCard(playerId, gridSize);
      if (!mounted) return false;
      setState(() {
        _cells = cells;
        _loading = false;
        _message = null;
      });
      return true;
    } catch (e) {
      debugPrint('Kart yüklenemedi: $e');
      if (!mounted) return false;
      setState(() {
        _loading = false;
        _canRetry = true;
        _message = 'Kart yüklenemedi. İnternetini kontrol edip tekrar dene.';
      });
      return false;
    }
  }

  Future<void> _loadCard() async {
    // Daha önce yapılmış çinkolar ekran açılınca tekrar kutlanmaz.
    if (await _fetchCells()) _celebratedCinkos.addAll(_cinkos);
  }

  void _retry() {
    setState(() {
      _loading = true;
      _message = null;
    });
    _loadCard();
  }

  Future<void> _openCell(CardCell cell) async {
    final changed = await showTaskDetail(
      context,
      cell: cell,
      canSwap: !_cells.any((c) => c.isSwapped),
      onComplete: (photoPath) => _repository.completeCell(cell.id, photoPath),
      onSwap: () => _repository.swapTask(cell.id),
    );
    if (changed != true || !mounted) return;

    // Kartın son hâlini Supabase'den al, sonra çinko var mı bak.
    if (await _fetchCells() && mounted) await _celebrateNewCinkos();
  }

  Future<void> _celebrateNewCinkos() async {
    final newCinkos = _cinkos.difference(_celebratedCinkos);
    if (newCinkos.isEmpty) return;
    _celebratedCinkos.addAll(newCinkos);

    final goToBoard = await showCinkoCelebration(
      context,
      cinkos: newCinkos,
      gridSize: _cardSize,
    );
    if (goToBoard != true || !mounted) return;

    // GEÇİCİ: Vision board ekranı #7'den gelecek, şimdilik boş bir sayfa açılır.
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const BoardScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tombala Kartı')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_message != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_message!, textAlign: TextAlign.center),
              if (_canRetry) ...[
                const SizedBox(height: 16),
                WhisgoButton(label: 'Tekrar dene', onPressed: _retry),
              ],
            ],
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: _cardSize,
      padding: const EdgeInsets.all(12),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 0.8,
      children: [
        for (final cell in _cells)
          _CellTile(
            cell: cell,
            fontSize: _cardSize == 5 ? 10 : 12,
            onTap: () => _openCell(cell),
          ),
      ],
    );
  }
}

/// Tek bir karenin görünümü. Açık kare koyu gri, kapanan kare kırmızı ve tikli.
class _CellTile extends StatelessWidget {
  const _CellTile({
    required this.cell,
    required this.fontSize,
    required this.onTap,
  });

  final CardCell cell;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = cell.isCompleted;

    return Material(
      color: done ? WhisgoColors.primary : WhisgoColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: done
              ? WhisgoColors.accent
              : WhisgoColors.muted.withValues(alpha: 0.25),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (done)
                const Icon(
                  Icons.check_circle,
                  size: 20,
                  color: WhisgoColors.accent,
                ),
              Flexible(
                child: Text(
                  cell.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: fontSize,
                    color: WhisgoColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

