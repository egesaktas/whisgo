# Yılbaşı Tombalası 🎄

Arkadaş grubunun yılbaşında birlikte oynadığı bir tombala. Kartta sayı yerine görevler var, oyunun sonunda herkesin elinde bir vision board kalıyor.

## Nasıl oynanıyor?

1. Arkadaşlar uygulamaya girer, herkese rastgele bir tombala kağıdı gelir.
2. Kağıtta yılbaşı görevleri ve yeni yıl hedefleri bulunur.
3. Görevler yapıldıkça vision board'a fotoğraf ve yazı eklenir.
4. Kağıdını ilk bitiren kazanır, sonunda herkesin kendi vision board'u olur.

Örnek görevler: yılbaşı şarkısı söyle, arkadaşına yeni yıl mesajı gönder, yılbaşı temalı fotoğraf çek.

## Ekranlar (taslak)

- Giriş
- Tombala kağıdı
- Puan durumu
- Vision board

## Karar bekleyenler

- [ ] Kağıtta kaç kare olacak? (öneri: 3x3)
- [ ] Yeni yıl hedefleri kazanmaya sayılacak mı, yoksa sadece vision board'a mı eklenecek?
- [ ] Görevin yapıldığını nasıl anlayacağız? (öneri: fotoğraf yüklemek)
- [ ] Mobil uygulama mı, telefonda açılan web uygulaması mı?
- [ ] Hangi teknolojileri kullanacağız?

## Görev dağılımı

| İş | Kapsam | Kim |
| --- | --- | --- |
| Tasarım ve içerik | Ekranların görünümü, renkler, görev listesi | Belli değil |
| Tombala | Rastgele kağıt, kare kapatma, fotoğraf yükleme, vision board | Belli değil |
| Oda ve veriler | Aynı oyuna girme, puan durumu, kayıtlar, proje iskeleti | Belli değil |

## Çalışma kuralları

- Doğrudan `main`'e kod atmıyoruz. Herkes kendi branch'inde çalışır, bitince pull request açar.
- Şifre ve API key'leri repoya yüklemiyoruz.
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
