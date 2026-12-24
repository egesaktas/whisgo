import 'package:material_ui/material_ui.dart';

class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vision Board')),
      body: const Center(
        child: Text('Vision Board Ekranı (BoardScreen)'),
      ),
    );
  }
}
