/// Karttaki tek bir kare. Alan adları card_cells tablosuyla uyumludur.
class CardCell {
  CardCell({required this.position, required this.title});

  final int position; // Karttaki sırası, 0'dan başlar
  final String title; // Görev metni
  String? photoPath; // Yüklenen fotoğrafın dosya yolu
  DateTime? completedAt; // Doluysa kare kapanmış demektir

  bool get isCompleted => completedAt != null;
}
