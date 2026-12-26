import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import '../../core/photo_upload_service.dart';
import '../../core/session.dart';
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
            await Navigator.of(context).push<String>(
              MaterialPageRoute(
                builder: (_) => PhotoUploadScreen(
                  uploadService: PhotoUploadService(client),
                  roomId: session.roomId,
                  userId: authUserId,
                  kind: PhotoKind.visionBoard,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

