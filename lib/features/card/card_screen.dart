import 'package:material_ui/material_ui.dart';

import 'card_cell.dart';
import 'card_tasks.dart';
import 'task_detail_sheet.dart';

// GEÇİCİ: Kart boyutu ileride odadan (card_size) gelecek. 3 ya da 4 olabilir.
const int gridSize = 4;

class CardScreen extends StatefulWidget {
  const CardScreen({super.key});

  @override
  State<CardScreen> createState() => _CardScreenState();
}

class _CardScreenState extends State<CardScreen> {
  late final List<CardCell> _cells;

  @override
  void initState() {
    super.initState();
    // Ekran açılınca kart bir kere oluşturulur.
    final tasks = pickRandomTasks(demoTasks, gridSize);
    _cells = [
      for (var i = 0; i < tasks.length; i++)
        CardCell(position: i, title: tasks[i]),
    ];
  }

  Future<void> _openCell(CardCell cell) async {
    final photoPath = await showTaskDetail(context, cell);
    // Fotoğraf yüklenmediyse kare açık kalır.
    if (photoPath == null || !mounted) return;

    setState(() {
      cell.photoPath = photoPath;
      cell.completedAt = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tombala Kartı')),
      body: GridView.count(
        crossAxisCount: gridSize,
        padding: const EdgeInsets.all(12),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.8,
        children: [
          for (final cell in _cells)
            _CellTile(cell: cell, onTap: () => _openCell(cell)),
        ],
      ),
    );
  }
}

/// Tek bir karenin görünümü. Açık kare açık renk, kapanan kare koyu ve tikli.
class _CellTile extends StatelessWidget {
  const _CellTile({required this.cell, required this.onTap});

  final CardCell cell;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final done = cell.isCompleted;
    final textColor = done ? colors.onPrimary : colors.onPrimaryContainer;

    return Material(
      color: done ? colors.primary : colors.primaryContainer,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (done) Icon(Icons.check_circle, size: 20, color: textColor),
              Flexible(
                child: Text(
                  cell.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: textColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
