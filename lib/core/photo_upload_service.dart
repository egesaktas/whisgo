import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum PhotoKind { task, visionBoard }

class PhotoUploadException implements Exception {
  const PhotoUploadException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PhotoUploadService {
  PhotoUploadService(
    this._client, {
    ImagePicker? picker,
    this.bucketName = 'photos',
    this.tableName = 'board_items',
  }) : _picker = picker ?? ImagePicker();

  final SupabaseClient _client;
  final ImagePicker _picker;
  final String bucketName;
  final String tableName;

  Future<XFile?> pickFromGallery() => _pick(ImageSource.gallery);
  Future<XFile?> pickFromCamera() => _pick(ImageSource.camera);

  Future<XFile?> _pick(ImageSource source) async {
    try {
      return await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 80,
      );
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('denied') || code.contains('permission')) {
        throw const PhotoUploadException(
          'Kamera veya galeri izni verilmedi. Ayarlardan izin açmalısın.',
        );
      }
      throw const PhotoUploadException(
        'Fotoğraf seçilirken bir sorun oluştu.',
      );
    } catch (_) {
      throw const PhotoUploadException(
        'Bağlantı veya cihaz hatası nedeniyle fotoğraf seçilemedi.',
      );
    }
  }

  Future<void> uploadPhoto({
    required String roomId,
    required String userId,
    required XFile file,
    required PhotoKind kind,
    String? cellKey,
    String? cinkoKey,
    String? caption,
  }) async {
    final trimmedCaption = caption?.trim() ?? '';

    if (kind == PhotoKind.visionBoard) {
      final key = (cinkoKey == null || cinkoKey.isEmpty) ? 'default' : cinkoKey;
      final existing = await _client
          .from(tableName)
          .select('id')
          .eq('room_id', roomId)
          .eq('player_id', userId)
          .eq('cinko_key', key)
          .maybeSingle();

      if (existing != null) {
        throw const PhotoUploadException(
          'Bu çinko için zaten bir hayal fotoğrafı ekledin.',
        );
      }
    }

    final ext = _extensionFromName(file.name);
    final folder = kind == PhotoKind.task ? 'tasks' : 'board';
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath = '$userId/$folder/$roomId/$stamp.$ext';

    try {
      final Uint8List bytes = await file.readAsBytes();
      await _client.storage.from(bucketName).uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(
              contentType: _mimeFromExt(ext),
              upsert: false,
            ),
          );

      if (kind == PhotoKind.task) {
        await _client.from('card_cells').update({
          'photo_path': storagePath,
          if (trimmedCaption.isNotEmpty) 'photo_caption': trimmedCaption,
        }).eq('room_id', roomId).eq('player_id', userId).eq('cell_key', cellKey ?? '');
      } else {
        await _client.from(tableName).insert({
          'room_id': roomId,
          'player_id': userId,
          'cinko_key': (cinkoKey == null || cinkoKey.isEmpty) ? 'default' : cinkoKey,
          'storage_path': storagePath,
          'caption': trimmedCaption.isEmpty ? null : trimmedCaption,
        });
      }
    } on PhotoUploadException {
      rethrow;
    } on StorageException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('row-level') || msg.contains('permission') || msg.contains('unauthorized')) {
        throw const PhotoUploadException(
          'Kendi klasörün dışında yükleme izni yok.',
        );
      }
      throw const PhotoUploadException(
        'İnternet veya depolama hatası nedeniyle fotoğraf yüklenemedi.',
      );
    } catch (_) {
      throw const PhotoUploadException(
        'İnternet bağlantısını kontrol edip tekrar dene.',
      );
    }
  }

  Future<String> createSignedUrl(String storagePath, {int expiresIn = 3600}) {
    return _client.storage.from(bucketName).createSignedUrl(storagePath, expiresIn);
  }

  String _extensionFromName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) return 'jpg';
    return name.substring(dot + 1).toLowerCase();
  }

  String _mimeFromExt(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}