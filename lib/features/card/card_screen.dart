import 'package:material_ui/material_ui.dart';

class CardScreen extends StatelessWidget {
  const CardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tombala Kartı')),
      body: const Center(
        child: Text('Tombala Kartı Ekranı (CardScreen)'),
      ),
    );
  }
}
