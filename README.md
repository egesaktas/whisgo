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
- Kart boyutunu odayı kuran seçer: 3x3, 4x4 ya da 5x5. Odadaki herkes aynı boyda oynar.
- Yatay ya da dikey bir sıradaki tüm görevler tamamlanınca çinko olur. Bir görev iki sırayı birden bitirirse iki çinko sayılır.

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
- Görev detayı ve fotoğraf yükleme
- Puan durumu
- Vision board

## Görev dağılımı

Herkes kendi parçasında hem ekranı hem Flutter'ı hem Supabase tarafını yapar. Böylece herkes projenin her tarafını öğrenir. Dağılım taslaktır, birlikte değiştirilebilir.

| Kim | 24 Aralık | 25 Aralık | 26 Aralık |
| --- | --- | --- | --- |
| **Efe** | [Proje iskeleti](https://github.com/egesaktas/whisgo/issues/1), [Supabase projesi ve oda tabloları](https://github.com/egesaktas/whisgo/issues/3) | [Oda ve puan durumu](https://github.com/egesaktas/whisgo/issues/5) | [Birleştirme ve APK](https://github.com/egesaktas/whisgo/issues/8) |
| **Sıla** | [Görev listesi ve oyun kuralları](https://github.com/egesaktas/whisgo/issues/4) | [Tombala kağıdı](https://github.com/egesaktas/whisgo/issues/6) | [Oyunu baştan sona test etme](https://github.com/egesaktas/whisgo/issues/9) |
| **Pınar** | [Ortak görünüm ve ekran çizimleri](https://github.com/egesaktas/whisgo/issues/2) | [Fotoğraf ve vision board](https://github.com/egesaktas/whisgo/issues/7) | [Sunum ve demo videosu](https://github.com/egesaktas/whisgo/issues/10) |

Günler hedeftir. İşini erken bitiren beklemeden sıradakine geçebilir.

Kimse kimseyi beklemesin diye:

- Başkasının parçası hazır değilse sahte veriyle devam et.
- Tablo ve sütun adlarını [ortak taslaktan](https://github.com/egesaktas/whisgo/issues/3) aynen kullan, böylece parçalar sonradan birleşir.
- Herkes kendi klasöründe çalışır, başkasının dosyasını değiştirmez.
- Çizim gelmediyse sade görünümle başla.

Eklemek istediğin bir şey ya da bulduğun bir hata varsa yeni issue açabilirsin.

## Yapay zekâ ile çalışma

- Issue metinleri yapay zekâ asistanına olduğu gibi yapıştırılabilir.
- Kendi issue'nla birlikte [tablo taslağını](https://github.com/egesaktas/whisgo/issues/3) da ver.
- Anlamadığın kodu `main`'e gönderme, önce yapay zekâya ya da takıma sor.
- Yapay zekâya şifre ve gizli key yapıştırma.

## Çalışma kuralları

- Doğrudan `main`'e kod atmıyoruz. Herkes kendi branch'inde çalışır, bitince pull request açar.
- Her pull request'e başka bir takım arkadaşı bakar.
- Şifre ve API key'leri repoya yüklemiyoruz. Supabase'in `service_role` / secret key'i uygulamaya da konmaz.
- Supabase tablolarında Row Level Security (RLS) açık olacak.
- Proje iskeleti ilk gün `main`'e eklenir, kod yazmaya onun üstünde başlanır.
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
  
## Gelistirme Ortami  
- **Flutter:** 3.50.4 (stable)  
- **Dart:** 3.14.4 
