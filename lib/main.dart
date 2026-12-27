import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import 'core/photo_approvals.dart';
import 'core/session.dart';
import 'core/supabase_config.dart';
import 'core/theme.dart';
import 'features/board/board_screen.dart';
import 'features/card/card_screen.dart';
import 'features/room/room_screen.dart';
import 'features/score/score_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );
  await Session.restoreFromSupabase();
  runApp(const WhisgoApp());
}

class WhisgoApp extends StatelessWidget {
  const WhisgoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Whisgo',
      theme: WhisgoTheme.darkTheme,
      // Sitede sağ altta Netlify yazısı duruyor. Butonların üstüne binmesin
      // diye uygulamanın altında onun için yer bırakılır.
      builder: (context, child) => ColoredBox(
        color: WhisgoColors.surface,
        child: Padding(
          padding: const EdgeInsets.only(bottom: kIsWeb ? 64 : 0),
          child: child,
        ),
      ),
      home: const MainScaffold(),
    );
  }
}

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;

  late final PhotoApprovals _approvals = PhotoApprovals(
    onNewPhotos: _showNewPhotos,
  );

  @override
  void initState() {
    super.initState();
    // İlk ekran çizildikten sonra başlar, bildirim gösterebilsin.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _approvals.start();
    });
  }

  @override
  void dispose() {
    _approvals.dispose();
    super.dispose();
  }

  /// Hangi sekmede olunursa olunsun yeni fotoğrafı haber verir.
  void _showNewPhotos(List<PendingPhoto> photos) {
    if (!mounted) return;
    final last = photos.last;
    final text = photos.length == 1
        ? '${last.playerName} yeni bir fotoğraf yükledi!'
        : '${photos.length} yeni fotoğraf onayını bekliyor!';

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: WhisgoColors.surface,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          // Butonlu bildirim kendiliğinden kapanmıyor, bu ayar kapatır.
          persist: false,
          content: Text(
            text,
            style: const TextStyle(color: WhisgoColors.text),
          ),
          action: SnackBarAction(
            label: 'İncele',
            textColor: WhisgoColors.accent,
            onPressed: () => _openPlayerCard(last),
          ),
        ),
      );
  }

  void _openPlayerCard(PendingPhoto photo) {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CardScreen(
          viewPlayerId: photo.playerId,
          viewPlayerName: photo.playerName,
        ),
      ),
    );
  }

  final List<Widget> _screens = const [
    RoomScreen(),
    CardScreen(),
    ScoreScreen(),
    BoardScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.meeting_room),
            label: 'Oda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.grid_view),
            label: 'Kart',
          ),
          NavigationDestination(
            // Onay bekleyen fotoğraf sayısı, bildirim kaçsa da burada görünür.
            icon: ValueListenableBuilder<List<PendingPhoto>>(
              valueListenable: _approvals.pending,
              builder: (context, photos, child) => Badge(
                isLabelVisible: photos.isNotEmpty,
                label: Text('${photos.length}'),
                child: child,
              ),
              child: const Icon(Icons.leaderboard),
            ),
            label: 'Puan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.dashboard),
            label: 'Board',
          ),
        ],
      ),
    );
  }
}
