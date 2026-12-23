# Whisgo 🎄

Arkadaş grubunun yılbaşında birlikte oynadığı mobil bir tombala. Kartta sayı yerine görevler var, oyunun sonunda herkesin elinde bir vision board kalıyor.

## Nasıl oynanıyor?

1. Arkadaşlar uygulamaya girer, herkese rastgele görevlerden oluşan bir tombala kağıdı gelir.
2. Görevi yapan fotoğrafını yükler, o kare kapanır.
3. Çinko yapan vision board'una geçer ve gerçekleşmesini istediği bir şeyin fotoğrafını ekler.
4. Kağıdını ilk bitiren kazanır, sonunda herkesin kendi vision board'u olur.

Örnek görevler: sıcak çikolata iç, yılbaşı temalı fotoğraf çek.

## Alınan kararlar

- Uygulama mobil olacak.
- Flutter ve Supabase kullanılacak.
- Görevler basit, kısa sürede yapılabilen ve fotoğrafla gösterilebilen şeyler olacak.
- Görevin yapıldığı, yüklenen fotoğraftan anlaşılacak.
- Vision board görevlerden bağımsız olacak. Her çinkoda board'a bir hayal fotoğrafı eklenecek.
- Görev listesini biz hazırlayıp sisteme yükleyeceğiz, uygulama kağıtlara rastgele dağıtacak.

## Karar bekleyenler

- [ ] Kağıtta kaç kare olacak?
- [ ] Çinko tam olarak ne zaman yapılmış sayılacak?

## Teknolojiler

| Teknoloji | Ne için |
| --- | --- |
| Flutter (Dart) | Mobil uygulama |
| Supabase | Veritabanı, fotoğraf saklama, canlı puan durumu |
| GitHub | Ortak kod ve pull request'ler |

## Gereklilikler

- [Git](https://git-scm.com/downloads) ya da [GitHub Desktop](https://desktop.github.com)
- [Flutter SDK](https://docs.flutter.dev/get-started) (stable sürüm, herkeste aynı sürüm olsun)
- [Android Studio](https://developer.android.com/studio) (Android SDK ve emülatör için)
- Kod editörü: VS Code (Flutter eklentisiyle) ya da Android Studio
- Test için Android telefon ya da emülatör
- iPhone'da denemek için Mac ve Xcode
- Supabase projesine erişim (tek ortak proje kullanılacak)

Kurulumu kontrol etmek için:

```bash
flutter doctor
```

Kullanılacak temel paketler: `supabase_flutter` (Supabase bağlantısı), `image_picker` (fotoğraf çekme ve seçme).

## Projeyi çalıştırma

Proje iskeleti repoya eklendikten sonra:

```bash
git clone https://github.com/egesaktas/whisgo.git
cd whisgo
flutter pub get
flutter run
```

## Ekranlar (taslak)

- Giriş
- Tombala kağıdı
- Puan durumu
- Vision board

## Görev dağılımı

Herkes bir parçayı baştan sona yapar: ekranını tasarlar, Flutter'da kodlar, Supabase'e bağlar. Böylece herkes projenin her tarafını öğrenir.

| Parça | Tasarım | Flutter | Supabase | Kim |
| --- | --- | --- | --- | --- |
| [1. Oda ve puan durumu](https://github.com/egesaktas/whisgo/issues/5) | Giriş ve puan ekranı | Oda kurma, kodla katılma | Odalar, oyuncular, canlı puan | Belli değil |
| [2. Tombala kağıdı](https://github.com/egesaktas/whisgo/issues/6) | Kağıt ekranı | Rastgele görev dağıtma, çinko kontrolü | Görev listesi, kağıtlar | Belli değil |
| [3. Fotoğraf ve vision board](https://github.com/egesaktas/whisgo/issues/7) | Fotoğraf yükleme ve board ekranı | Fotoğraf çekme ve seçme | Fotoğraf saklama, board kayıtları | Belli değil |

Hep birlikte yapılacaklar:

1. [Proje iskeletini kurma](https://github.com/egesaktas/whisgo/issues/1)
2. [Tasarım dilini belirleme](https://github.com/egesaktas/whisgo/issues/2)
3. [Supabase projesi ve tablolar](https://github.com/egesaktas/whisgo/issues/3)
4. [Görev listesini hazırlama](https://github.com/egesaktas/whisgo/issues/4)
5. [Birleştirme, test ve sunum](https://github.com/egesaktas/whisgo/issues/8) (parçalar bitince)

## Çalışma kuralları

- Doğrudan `main`'e kod atmıyoruz. Herkes kendi branch'inde çalışır, bitince pull request açar.
- Her pull request'e başka bir takım arkadaşı bakar.
- Şifre ve API key'leri repoya yüklemiyoruz. Supabase'in `service_role` / secret key'i uygulamaya da konmaz.
- Supabase tablolarında Row Level Security (RLS) açık olacak.
- Proje iskeleti birlikte kurulur, parçalara ondan sonra başlanır.
- Önce ekranlar sahte verilerle çalışır, sonra Supabase'e bağlanır.
- Takılan gruba yazar, beklemez.

Yeni bir işe başlarken:

```bash
git checkout main
git pull
git checkout -b ozellik/yaptigin-is
```

İş bitince:

```bash
git add .
git commit -m "Ne yaptığını kısaca yaz"
git push -u origin ozellik/yaptigin-is
```

Sonra GitHub'da pull request aç.
