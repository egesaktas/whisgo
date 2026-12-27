import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import '../../core/photo_upload_service.dart';
import '../../core/session.dart';
import '../card/card_repository.dart';
import '../card/cinko.dart';
import '../photo_upload_screen.dart';
import '../vision_board_screen.dart';

class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ActiveSession?>(
      valueListenable: Session.current,
      builder: (context, session, _) {
        final client = Supabase.instance.client;
        final authUserId = client.auth.currentUser?.id;

        if (session == null || authUserId == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Vision Board')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Vision Board\'unu görmek için önce bir odaya katılmalısın.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return VisionBoardScreen(
          client: client,
          roomId: session.roomId,
          playerId: authUserId,
          playerName: session.playerName,
          onAddPhoto: () async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              final gridSize = await CardRepository().fetchCardSize(session.roomId);
              final playerId = Session.playerId ?? authUserId;
              final cells = await CardRepository().loadOrCreateCard(
                playerId,
                gridSize,
              );

              // Sadece onaylanan kareler çinkoya sayılır.
              final completed = <int>{};
              for (var i = 0; i < cells.length; i++) {
                if (cells[i].isCounted) completed.add(i);
              }

              final earnedCinkos = findCinkos(completed, gridSize);
              if (earnedCinkos.isEmpty) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Fotoğraf eklemek için önce bir çinko yapmalısın.'),
                  ),
                );
                return;
              }

              final existingRows = await client
                  .from('board_items')
                  .select('cinko_key')
                  .eq('room_id', session.roomId)
                  .eq('player_id', authUserId);

              final usedKeys = existingRows
                  .map((r) => r['cinko_key'] as String?)
                  .whereType<String>()
                  .toSet();

              final availableCinko = earnedCinkos.firstWhere(
                (key) => !usedKeys.contains(key),
                orElse: () => '',
              );

              if (availableCinko.isEmpty) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Kazandığın tüm çinkolar için zaten fotoğraf ekledin.'),
                  ),
                );
                return;
              }

              if (!context.mounted) return;
              await Navigator.of(context).push<String>(
                MaterialPageRoute(
                  builder: (_) => PhotoUploadScreen(
                    uploadService: PhotoUploadService(client),
                    roomId: session.roomId,
                    userId: authUserId,
                    kind: PhotoKind.visionBoard,
                    cinkoKey: availableCinko,
                  ),
                ),
              );
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(content: Text('Çinko kontrolü başarısız: $e')),
              );
            }
          },
        );
      },
    );
  }
}
