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
import 'task_photo.dart';
import 'win_celebration.dart';

class CardScreen extends StatefulWidget {
  const CardScreen({
    super.key,
    this.viewPlayerId,
    this.viewPlayerName,
  });

  /// Doluysa başka bir oyuncunun kartı salt okunur / onay modunda açılır.
  final String? viewPlayerId;
  final String? viewPlayerName;

  bool get isReadOnly =>
      viewPlayerId != null && viewPlayerId != Session.playerId;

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
      if (cell.isApproved || (cell.isCompleted && cell.verificationStatus == 'none'))
        cell.position,
  }, _cardSize);

  @override
  void initState() {
    super.initState();
    _loadCard();
  }

  /// Kartı Supabase'den getirir. Başarılı olursa true döndürür.
  Future<bool> _fetchCells() async {
    final roomId = Session.roomId;
    final targetPlayerId = widget.viewPlayerId ?? Session.playerId;
    if (roomId == null || targetPlayerId == null) {
      setState(() {
        _loading = false;
        _canRetry = false;
        _message = 'Kartı görmek için önce Oda sekmesinden bir odaya gir.';
      });
      return false;
    }

    try {
      final List<CardCell> cells;
      if (widget.isReadOnly) {
        cells = await _repository.fetchPlayerCard(targetPlayerId);
      } else {
        final gridSize = await _repository.fetchCardSize(roomId);
        cells = await _repository.loadOrCreateCard(targetPlayerId, gridSize);
      }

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
    final photoPath = cell.photoPath;

    // Başkasının kartı görüntüleniyorsa:
    if (widget.isReadOnly) {
      if (cell.isPending && photoPath != null) {
        await _showVerificationDialog(cell, photoPath);
      } else if (cell.isCompleted && photoPath != null) {
        await showTaskPhoto(context, photoPath: photoPath, title: cell.title);
      }
      return;
    }

    // Kendi kartında kapanmış veya onay bekleyen karede fotoğraf büyük açılır.
    if (cell.isCompleted && photoPath != null) {
      await showTaskPhoto(context, photoPath: photoPath, title: cell.title);
      return;
    }

    final changed = await showTaskDetail(
      context,
      cell: cell,
      canSwap: !_cells.any((c) => c.isSwapped),
      onComplete: (photoPath) => _repository.completeCell(cell.id, photoPath),
      onSwap: () => _repository.swapTask(cell.id),
    );
    if (changed != true || !mounted) return;

    // Kartın son hâlini Supabase'den al, sonra çinko var mı bak.
    if (!await _fetchCells()) return;
    final isWinner = await _isWinner();
    if (!mounted) return;

    if (isWinner) {
      await _celebrateWin();
    } else {
      await _celebrateNewCinkos();
    }
  }

  Future<void> _showVerificationDialog(CardCell cell, String photoPath) async {
    final verifierId = Session.playerId;
    if (verifierId == null) return;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: WhisgoColors.surface,
        title: Text(
          cell.title,
          style: const TextStyle(color: WhisgoColors.text, fontSize: 16),
        ),
        content: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 280,
            width: 280,
            child: TaskPhoto(
              photoPath: photoPath,
              cacheWidth: 600,
              fallback: const Center(
                child: Text(
                  'Fotoğraf yüklenemedi',
                  style: TextStyle(color: WhisgoColors.muted),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Reddet',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WhisgoColors.accent,
              foregroundColor: WhisgoColors.background,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Onayla'),
          ),
        ],
      ),
    );

    if (result == null || !mounted) return;

    try {
      await _repository.verifyCell(
        cellId: cell.id,
        verifierPlayerId: verifierId,
        approved: result,
      );
      await _fetchCells();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('İşlem başarısız: $e')),
      );
    }
  }

  /// Kartın tamamı bittiyse ve ilk bitiren bu oyuncuysa true döner.
  Future<bool> _isWinner() async {
    final roomId = Session.roomId;
    if (roomId == null || !_cells.every((c) => c.isCompleted)) return false;
    try {
      return await _repository.fetchWinnerId(roomId) == Session.playerId;
    } catch (e) {
      debugPrint('Kazanan okunamadı: $e');
      return false;
    }
  }

  Future<void> _celebrateWin() async {
    _celebratedCinkos.addAll(_cinkos);

    final goToBoard = await showWinCelebration(
      context,
      playerName: Session.playerName ?? 'Oyuncu',
    );
    if (goToBoard == true && mounted) await _openBoard();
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
    if (goToBoard == true && mounted) await _openBoard();
  }

  Future<void> _openBoard() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (context) => const BoardScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final title = widget.isReadOnly
        ? '${widget.viewPlayerName ?? 'Oyuncu'} - Kartı'
        : 'Tombala Kartı';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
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

    final approvedCount = _cells
        .where((c) => c.isApproved || (c.isCompleted && c.verificationStatus == 'none'))
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Text(
            widget.isReadOnly
                ? '${widget.viewPlayerName ?? 'Oyuncu'} Kartı'
                : 'Yılbaşı Tombala Kartı',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _cells.isEmpty ? 0 : approvedCount / _cells.length,
                    minHeight: 8,
                    backgroundColor: WhisgoColors.surface,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(WhisgoColors.accent),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$approvedCount/${_cells.length}',
                style: const TextStyle(
                  color: WhisgoColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: _cardSize,
            padding: const EdgeInsets.all(12),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.8,
            children: [
              for (final cell in _cells)
                _CellTile(
                  key: ValueKey(cell.id),
                  cell: cell,
                  fontSize: _cardSize == 5 ? 10 : 12,
                  onTap: () => _openCell(cell),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CellTile extends StatelessWidget {
  const _CellTile({
    super.key,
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
    final pending = cell.isPending;
    final photoPath = cell.photoPath;

    return Material(
      color: done ? WhisgoColors.primary : WhisgoColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: pending ? Colors.orangeAccent : WhisgoColors.accent,
          width: done ? 2 : 1.2,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (done && photoPath != null)
            TaskPhoto(
              photoPath: photoPath,
              cacheWidth: 400,
              fallback: _title(),
            )
          else
            _title(),
          if (done)
            Positioned(
              top: 4,
              right: 4,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: WhisgoColors.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  pending ? Icons.hourglass_top : Icons.check_circle,
                  size: 22,
                  color: pending ? Colors.orangeAccent : WhisgoColors.accent,
                ),
              ),
            ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: onTap),
          ),
        ],
      ),
    );
  }

  Widget _title() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            cell.title.replaceAll(' ', '\n'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: fontSize, color: WhisgoColors.text),
          ),
        ),
      ),
    );
  }
}
