import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PhotoUploadService {
  PhotoUploadService(this._client, {ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final SupabaseClient _client;
  final ImagePicker _picker;

  static const String bucketName = 'board-photos';

  Future<XFile?> pickFromGallery() {
    return _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
  }

  Future<String> uploadBoardPhoto({
    required String roomId,
    required String playerId,
    required XFile file,
    String? cellKey,
    String? caption,
  }) async {
    final Uint8List bytes = await file.readAsBytes();
    final String ext = _extensionFromName(file.name);
    final String storagePath =
        '$roomId/$playerId/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _client.storage.from(bucketName).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: _contentType(ext),
            upsert: false,
          ),
        );

    await _client.from('board_photos').insert({
      'room_id': roomId,
      'player_id': playerId,
      'storage_path': storagePath,
      if (cellKey != null) 'cell_key': cellKey,
      if (caption != null && caption.trim().isNotEmpty)
        'caption': caption.trim(),
    });

    return storagePath;
  }

  String _extensionFromName(String name) {
    final int dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) return 'jpg';
    return name.substring(dot + 1).toLowerCase();
  }

  String _contentType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }
}