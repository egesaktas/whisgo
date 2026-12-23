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

| İş | Kapsam | Kim |
| --- | --- | --- |
| Tasarım ve içerik | Ekranların görünümü, renkler, görev listesi | Belli değil |
| Tombala | Rastgele kağıt, kare kapatma, fotoğraf yükleme, vision board | Belli değil |
| Oda ve veriler | Aynı oyuna girme, puan durumu, kayıtlar, proje iskeleti | Belli değil |

## Çalışma kuralları

- Doğrudan `main`'e kod atmıyoruz. Herkes kendi branch'inde çalışır, bitince pull request açar.
- Şifre ve API key'leri repoya yüklemiyoruz. Supabase'in `service_role` / secret key'i uygulamaya da konmaz.
- Supabase tablolarında Row Level Security (RLS) açık olacak.
- Proje iskeletini tek kişi kurar, diğerleri ondan sonra başlar.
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
