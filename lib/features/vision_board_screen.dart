import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VisionBoardScreen extends StatelessWidget {
  const VisionBoardScreen({
    super.key,
    required this.client,
    required this.roomId,
    this.onAddPhoto,
  });

  final SupabaseClient client;
  final String roomId;
  final VoidCallback? onAddPhoto;

  static const Color _crimson = Color(0xFF9B1B30);
  static const Color _gold = Color(0xFFF3B738);
  static const Color _darkPine = Color(0xFF0C2B1A);
  static const Color _cardBg = Color(0xFF163E28);

  @override
  Widget build(BuildContext context) {
    final stream = client
        .from('board_photos')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: false);

    return Scaffold(
      backgroundColor: _darkPine,
      appBar: AppBar(
        backgroundColor: _crimson,
        foregroundColor: _gold,
        centerTitle: true,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.park_outlined, color: _gold, size: 24),
            SizedBox(width: 8),
            Text(
              'PINAR\'IN VISION BOARD\'U',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            SizedBox(width: 8),
            Icon(Icons.auto_awesome, color: _gold, size: 20),
          ],
        ),
        elevation: 4,
      ),
      floatingActionButton: onAddPhoto == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: _crimson,
              foregroundColor: _gold,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: _gold, width: 1.5),
              ),
              onPressed: onAddPhoto,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text(
                'Yeni Manifest Ekle 🎁',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
      body: StreamBuilder<List>>(
        stream: stream,
        builder: (context, snapshot) {
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return Center(
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: _crimson.withValues(alpha: 0.3),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.card_giftcard, color: _gold, size: 48),
                    const SizedBox(height: 14),
                    const Text(
                      'Henüz fotoğraf eklenmemiş! 🎄',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'İlk manifest fotoğrafını yükle,\npanonu canlandır.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final path = item['storage_path'] as String? ?? '';
              final caption = item['caption'] as String? ?? '';
              final url = client.storage.from('board-photos').getPublicUrl(path);

              return Container(
                decoration: BoxDecoration(
                  color: _cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(14),
                        ),
                        child: Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                            child: Icon(Icons.broken_image, color: _gold),
                          ),
                        ),
                      ),
                    ),
                    if (caption.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}