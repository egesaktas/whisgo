import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../core/photo_upload_service.dart';
import '../core/theme.dart';

class PhotoUploadScreen extends StatefulWidget {
  const PhotoUploadScreen({
    super.key,
    required this.uploadService,
    required this.roomId,
    required this.userId,
    required this.kind,
    this.cellKey,
    this.cinkoKey,
  });

  final PhotoUploadService uploadService;
  final String roomId;
  final String userId;
  final PhotoKind kind;
  final String? cellKey;
  final String? cinkoKey;

  @override
  State<PhotoUploadScreen> createState() => _PhotoUploadScreenState();
}

class _PhotoUploadScreenState extends State<PhotoUploadScreen> {
  final TextEditingController _captionController = TextEditingController();
  XFile? _selectedFile;
  Uint8List? _previewBytes;
  bool _isUploading = false;

  static const Color _pineGreen = Color(0xFF2E6F52);

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _selectPhoto({required bool fromCamera}) async {
    if (_isUploading) return;
    try {
      final file = fromCamera
          ? await widget.uploadService.pickFromCamera()
          : await widget.uploadService.pickFromGallery();
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _previewBytes = bytes;
      });
    } on PhotoUploadException catch (e) {
      _showMessage(e.message, isError: true);
    }
  }

  void _clearSelection() {
    if (_isUploading) return;
    setState(() {
      _selectedFile = null;
      _previewBytes = null;
    });
  }

  Future<void> _upload() async {
    final file = _selectedFile;
    if (file == null || _isUploading) return;
    setState(() => _isUploading = true);
    try {
      final storagePath = await widget.uploadService.uploadPhoto(
        roomId: widget.roomId,
        userId: widget.userId,
        file: file,
        kind: widget.kind,
        cellKey: widget.cellKey,
        cinkoKey: widget.cinkoKey,
        caption: _captionController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(storagePath);
    } on PhotoUploadException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Yükleme başarısız: $e',isError: true);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? WhisgoColors.primary : _pineGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WhisgoColors.background,
      appBar: AppBar(
        backgroundColor: WhisgoColors.surface,
        foregroundColor: WhisgoColors.text,
        elevation: 0,
        centerTitle: true,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 18, color: WhisgoColors.accent),
            SizedBox(width: 8),
            Text(
              'Fotoğraf Yükle',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: WhisgoColors.primary.withValues(alpha: 0.45),
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: 300,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                WhisgoColors.primary.withValues(alpha: 0.35),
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
                            boxShadow: [
                              BoxShadow(
                                color: WhisgoColors.accent.withValues(alpha: 0.14),
                                blurRadius: 16,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(14),
                          child: _previewBytes != null
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.memory(
                                        _previewBytes!,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Material(
                                        color: WhisgoColors.background
                                            .withValues(alpha: 0.85),
                                        shape: const CircleBorder(),
                                        child: IconButton(
                                          onPressed: _clearSelection,
                                          icon: const Icon(
                                            Icons.close,
                                            color: WhisgoColors.accent,
                                            size: 20,
                                          ),
                                          tooltip: 'Seçimi kaldır',
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.celebration,
                                      color: WhisgoColors.accent,
                                      size: 48,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Kamera veya galeriden bir kare seç',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: WhisgoColors.text,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Yılbaşı panon veya görevin için anı ekle',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: WhisgoColors.muted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: WhisgoColors.accent,
                                  backgroundColor: WhisgoColors.surface,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  side: const BorderSide(
                                    color: WhisgoColors.accent,
                                    width: 1.2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isUploading
                                    ? null
                                    : () => _selectPhoto(fromCamera: true),
                                icon: const Icon(Icons.photo_camera),
                                label: const Text(
                                  'Kamera',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: WhisgoColors.accent,
                                  backgroundColor: WhisgoColors.surface,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  side: const BorderSide(
                                    color: WhisgoColors.accent,
                                    width: 1.2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isUploading
                                    ? null
                                    : () => _selectPhoto(fromCamera: false),
                                icon: const Icon(Icons.photo_library),
                                label: const Text(
                                  'Galeri',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (widget.kind == PhotoKind.visionBoard)
                        TextField(
                          controller: _captionController,
                          enabled: !_isUploading,
                          style: const TextStyle(color: WhisgoColors.text),
                          decoration: InputDecoration(
                            labelText: 'Not (opsiyonel)',
                            labelStyle: const TextStyle(color: WhisgoColors.accent),
                            filled: true,
                            fillColor: WhisgoColors.surface,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: WhisgoColors.primary.withValues(alpha: 0.65),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: WhisgoColors.accent,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: WhisgoColors.primary,
                        foregroundColor: WhisgoColors.text,
                        disabledBackgroundColor:
                            WhisgoColors.surface.withValues(alpha: 0.7),
                        disabledForegroundColor: WhisgoColors.muted,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(
                            color: WhisgoColors.accent,
                            width: 1.4,
                          ),
                        ),
                      ),
                      onPressed:
                          (_selectedFile == null || _isUploading) ? null : _upload,
                      icon: _isUploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: WhisgoColors.accent,
                              ),
                            )
                          : const Icon(Icons.upload_rounded),
                      label: Text(
                        _isUploading ? 'Yükleniyor...' : 'Yükle',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

