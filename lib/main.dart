import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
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
        destinations: const [
          NavigationDestination(icon: Icon(Icons.meeting_room), label: 'Oda'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Kart'),
          NavigationDestination(icon: Icon(Icons.leaderboard), label: 'Puan'),
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Board'),
        ],
      ),
    );
  }
}
