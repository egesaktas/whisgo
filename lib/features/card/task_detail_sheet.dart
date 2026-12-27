import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import '../../core/photo_upload_service.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/whisgo_components.dart';
import '../photo_upload_screen.dart';
import 'card_cell.dart';

/// Gerçek fotoğraf yükleme ekranını açar ve dönen dosya yolunu verir.
/// Oyuncu fotoğraf seçmekten vazgeçerse null döner.
Future<String?> uploadTaskPhoto(BuildContext context, {required String cellKey}) async {
  final session = Session.current.value;
  final authUserId = Supabase.instance.client.auth.currentUser?.id;
  if (session == null || authUserId == null) return null;

  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => PhotoUploadScreen(
        uploadService: PhotoUploadService(Supabase.instance.client),
        roomId: session.roomId,
        userId: authUserId,
        kind: PhotoKind.task,
        cellKey: cellKey,
      ),
    ),
  );
}

/// Görev detayını açar. Karede bir şey değiştiyse true döndürür.
Future<bool?> showTaskDetail(
  BuildContext context, {
  required CardCell cell,
  required bool canSwap,
  required Future<void> Function(String photoPath) onComplete,
  required Future<void> Function() onSwap,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    enableDrag: false,
    isScrollControlled: true,
    builder: (context) => TaskDetailSheet(
      cell: cell,
      canSwap: canSwap,
      onComplete: onComplete,
      onSwap: onSwap,
    ),
  );
}

class TaskDetailSheet extends StatefulWidget {
  const TaskDetailSheet({
    super.key,
    required this.cell,
    required this.canSwap,
    required this.onComplete,
    required this.onSwap,
  });

  final CardCell cell;
  final bool canSwap; // Görev değiştirme hakkı duruyor mu?
  final Future<void> Function(String photoPath) onComplete;
  final Future<void> Function() onSwap;

  @override
  State<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends State<TaskDetailSheet> {
  bool _busy = false;
  String? _error;

  /// İşlemi çalıştırır. İşlem true döndürürse pencere kapanır,
  /// hata çıkarsa pencere açık kalır ve mesaj gösterilir.
  Future<void> _run(Future<bool> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    var changed = false;
    String? error;
    try {
      changed = await action();
    } on PostgrestException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Bir sorun çıktı. İnternetini kontrol edip tekrar dene.';
    }

    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (changed) Navigator.of(context).pop(true);
  }

  Future<void> _upload() => _run(() async {
    final photoPath = await uploadTaskPhoto(context, cellKey: widget.cell.id);
    if (photoPath == null) return false;
    await widget.onComplete(photoPath);
    return true;
  });

  Future<void> _swap() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Görev değişsin mi?'),
        content: const Text(
          'Bu hakkı oyun boyunca 1 kez kullanabilirsin. '
          'Yeni görev rastgele gelir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(foregroundColor: WhisgoColors.muted),
            child: const Text('Vazgeç'),
          ),
          WhisgoButton(
            label: 'Değiştir',
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _run(() async {
      await widget.onSwap();
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // İşlem sürerken pencere kapanmasın.
      canPop: !_busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
  width: double.infinity,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  decoration: BoxDecoration(
    color: WhisgoColors.surface,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: WhisgoColors.accent, width: 1.5),
  ),
  child: Text(
    widget.cell.title,
    textAlign: TextAlign.center,
    style: const TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: WhisgoColors.text,
    ),
  ),
),
              const SizedBox(height: 24),
              if (widget.cell.isCompleted)
                const Text('Bu görev tamamlandı 🎉', textAlign: TextAlign.center)
              else ...[
                WhisgoButton(
                  label: _busy ? 'Bekle...' : 'Fotoğraf yükle',
                  icon: Icons.photo_camera,
                  onPressed: _busy ? null : _upload,
                ),
                if (widget.canSwap) ...[
                  const SizedBox(height: 12),
                  WhisgoButton(
                    label: 'Görevi değiştir (1 hak)',
                    icon: Icons.shuffle,
                    outlined: true,
                    onPressed: _busy ? null : _swap,
                  ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: WhisgoColors.accent),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

