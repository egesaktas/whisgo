import 'package:material_ui/material_ui.dart';

import 'card_cell.dart';

// GEÇİCİ: Gerçek fotoğraf yükleme kodu #7'den gelecek.
// Şimdilik 1 saniye bekleyip sahte bir dosya yolu döndürür.
Future<String?> uploadTaskPhoto() async {
  await Future.delayed(const Duration(seconds: 1));
  return 'demo-user/tasks/demo-photo.jpg';
}

/// Görev detayını açar. Fotoğraf yüklenirse dosya yolunu,
/// yüklenmeden kapatılırsa null döndürür.
Future<String?> showTaskDetail(BuildContext context, CardCell cell) {
  return showModalBottomSheet<String>(
    context: context,
    enableDrag: false,
    builder: (context) => TaskDetailSheet(cell: cell),
  );
}

class TaskDetailSheet extends StatefulWidget {
  const TaskDetailSheet({super.key, required this.cell});

  final CardCell cell;

  @override
  State<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends State<TaskDetailSheet> {
  bool _uploading = false;
  String? _error;

  Future<void> _upload() async {
    setState(() {
      _uploading = true;
      _error = null;
    });

    String? path;
    String? error;
    try {
      path = await uploadTaskPhoto();
    } catch (_) {
      error = 'Fotoğraf yüklenemedi, tekrar dene.';
    }

    if (!mounted) return;

    setState(() {
      _uploading = false;
      _error = error;
    });

    if (path != null) Navigator.of(context).pop(path);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      // Yükleme sürerken pencere kapanmasın.
      canPop: !_uploading,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.cell.title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              if (widget.cell.isCompleted)
                const Text('Bu görev tamamlandı 🎉', textAlign: TextAlign.center)
              else
                FilledButton.icon(
                  onPressed: _uploading ? null : _upload,
                  icon: const Icon(Icons.photo_camera),
                  label: Text(_uploading ? 'Yükleniyor...' : 'Fotoğraf yükle'),
                ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
