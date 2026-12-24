import 'dart:math';

// GEÇİCİ: Görevler ileride Supabase'deki tasks tablosundan gelecek.
const List<String> demoTasks = [
  'Kırmızı 3 eşyanın fotoğrafını çek',
  'Yeşil 3 eşyanın fotoğrafını çek',
  'Beyaz 3 eşyanın fotoğrafını çek',
  'Altın ya da gümüş eşya bul',
  'Kış renklerinde 5 eşya diz',
  'Kırmızı ve yeşili birlikte fotoğrafla',
  'Yıldız şeklinde bir nesne bul',
  'Kırmızı bir kalp bul',
  'Yılbaşı ışığı gibi parlayan şey bul',
  'En sevdiğin kupayla fotoğraf çek',
  'En sevdiğin battaniyeyle fotoğraf çek',
  'Kağıttan küçük bir yıldız yap',
  'Kağıttan kar tanesi kes',
  'Kağıttan yılbaşı süsü yap',
  'Kağıttan mini çam ağacı yap',
  'Kağıttan yılbaşı şapkası yap',
  'Bir dakikada kış resmi çiz',
  'Bir dakikada kardan adam çiz',
  'Gözün kapalı yılbaşı ağacı çiz',
  'Baş harfinle yılbaşı tasarımı yap',
  'Bir nesneyi komik kardan adama çevir',
  'Bir nesneyi penguene çevir',
  'Kırmızı yeşil mini kolaj yap',
  'Mavi beyaz kış kolajı yap',
  'Mini yılbaşı kartını hazırla',
  'Masanı yılbaşı için düzenle',
  'Kapını yılbaşı için süsle',
  'Eşyalarla "2027" yaz',
  'Yılbaşı atıştırmalık tabağı hazırla',
  'Meyvelerden yılbaşı figürü yap',
  'Atıştırmalıklardan kardan adam yap',
  'En sevdiğin kış içeceğini hazırla',
  'İçeceğini yılbaşı için süsle',
  'Yılbaşı kombinini fotoğrafla',
  'En kalın kışlıklarını giy',
  'En komik kışlık çorabını giy',
  'Yılbaşı temalı film aç',
  'Yılbaşı şarkısında dans et',
  'Kardan adam gibi poz ver',
  'Buz tutmuş gibi poz ver',
  'Sıcak çikolata iç',
  'Kaşık mikrofonla yılbaşı şarkısı söyle',
  'Hediye paketi gibi poz ver',
  'Yılbaşı geri sayımı pozu ver',
  'Yeni yıl dileğini kağıda yaz',
  "2027'de okuyacağın kitabı seç",
  "2027'de gitmek istediğin yeri çiz",
  "2027'de deneyeceğin hobiyi canlandır",
  "2026'nın en güzel fotoğrafını göster",
  "2026'nın en komik fotoğrafını göster",
];

/// Görev havuzundan bir karta yetecek kadar rastgele görev seçer.
/// Liste karıştırılıp baştan alındığı için aynı görev iki kez çıkmaz.
List<String> pickRandomTasks(List<String> pool, int gridSize, {Random? random}) {
  final shuffled = [...pool]..shuffle(random);
  return shuffled.take(gridSize * gridSize).toList();
}
