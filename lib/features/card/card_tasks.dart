import 'dart:math';

/// Görev havuzundan bir karta yetecek kadar rastgele görev seçer.
/// Liste karıştırılıp baştan alındığı için aynı görev iki kez çıkmaz.
List<T> pickRandomTasks<T>(List<T> pool, int gridSize, {Random? random}) {
  final shuffled = [...pool]..shuffle(random);
  return shuffled.take(gridSize * gridSize).toList();
}
