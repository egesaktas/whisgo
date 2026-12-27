import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/photo_upload_service.dart';
import '../../core/theme.dart';

/// Yüklenen görev fotoğrafını gösterir.
/// Fotoğraflar herkese açık değil, bu yüzden 1 saatlik özel link alınır.
class TaskPhoto extends StatefulWidget {
  const TaskPhoto({
    super.key,
    required this.photoPath,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.cacheWidth,
  });

  final String photoPath;
  final Widget fallback; // Fotoğraf açılamazsa gösterilir
  final BoxFit fit;
  final int? cacheWidth; // Küçük karelerde telefonu yormamak için

  @override
  State<TaskPhoto> createState() => _TaskPhotoState();
}

class _TaskPhotoState extends State<TaskPhoto> {
  late Future<String> _url = _createUrl();

  Future<String> _createUrl() => PhotoUploadService(
    Supabase.instance.client,
  ).createSignedUrl(widget.photoPath);

  @override
  void didUpdateWidget(TaskPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoPath != widget.photoPath) _url = _createUrl();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _url,
      builder: (context, snapshot) {
        if (snapshot.hasError) return widget.fallback;
        if (!snapshot.hasData) return const _Loading();

        return Image.network(
          snapshot.data!,
          fit: widget.fit,
          cacheWidth: widget.cacheWidth,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : const _Loading(),
          errorBuilder: (context, error, stackTrace) => widget.fallback,
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: WhisgoColors.accent,
        ),
      ),
    );
  }
}

/// Fotoğrafı tam ekranda büyük açar. İki parmakla yakınlaştırılabilir.
Future<void> showTaskPhoto(
  BuildContext context, {
  required String photoPath,
  required String title,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text('Görev fotoğrafı')),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: InteractiveViewer(
                  child: SizedBox.expand(
                    child: TaskPhoto(
                      photoPath: photoPath,
                      fit: BoxFit.contain,
                      fallback: const Center(
                        child: Text('Fotoğraf açılamadı.'),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: WhisgoColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
