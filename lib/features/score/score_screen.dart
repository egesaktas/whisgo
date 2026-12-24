import 'package:material_ui/material_ui.dart';

class ScoreScreen extends StatelessWidget {
  const ScoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Puan Durumu')),
      body: const Center(
        child: Text('Puan Durumu Ekranı (ScoreScreen)'),
      ),
    );
  }
}
