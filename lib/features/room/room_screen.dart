import 'package:material_ui/material_ui.dart';

class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Oda / Giriş')),
      body: const Center(
        child: Text('Oda Ekranı (RoomScreen)'),
      ),
    );
  }
}
