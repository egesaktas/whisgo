/// Karttaki tek bir kare. card_cells tablosundaki bir satıra karşılık gelir.
class CardCell {
  CardCell({
    required this.id,
    required this.position,
    required this.title,
    this.photoPath,
    this.completedAt,
    this.swappedAt,
  });

  /// Supabase'den gelen satırı kareye çevirir.
  factory CardCell.fromMap(Map<String, dynamic> map) {
    final completedAt = map['completed_at'] as String?;
    final swappedAt = map['swapped_at'] as String?;

    return CardCell(
      id: map['id'] as String,
      position: map['position'] as int,
      title: (map['tasks'] as Map<String, dynamic>)['title'] as String,
      photoPath: map['photo_path'] as String?,
      completedAt: completedAt == null ? null : DateTime.parse(completedAt),
      swappedAt: swappedAt == null ? null : DateTime.parse(swappedAt),
    );
  }

  final String id;
  final int position; // Karttaki sırası, 0'dan başlar
  final String title; // Görev metni
  final String? photoPath; // Yüklenen fotoğrafın dosya yolu
  final DateTime? completedAt; // Doluysa kare kapanmış demektir
  final DateTime? swappedAt; // Doluysa bu karenin görevi değiştirilmiştir

  bool get isCompleted => completedAt != null;
  bool get isSwapped => swappedAt != null;
}
