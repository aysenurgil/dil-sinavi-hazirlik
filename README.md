<p align="center"><img src="store/play-icon-512.png" width="96" alt="Uygulama ikonu: buzdağı"></p>
<h1 align="center">Dil Sınavı Hazırlık</h1>
<p align="center">YDS, YÖKDİL, e-TEP, TOEFL iBT, PTE Academic ve IELTS için akademik İngilizce kelimeleri kısa turlarla öğreten uygulama.<br>iOS, Android ve katlanır telefonlar.</p>
<p align="center"><a href="https://github.com/aysenurgil/dil-sinavi-hazirlik/actions/workflows/ci.yml"><img src="https://github.com/aysenurgil/dil-sinavi-hazirlik/actions/workflows/ci.yml/badge.svg" alt="CI durumu"></a></p>

![Bugün, kelime kartı, kartın arkası, boşluk doldurma ve Profil ekranları](docs/ekran/telefon.png)

> **Durum:** Uygulama yazıldı, otomatik testleri var; mağazaya henüz hazır değil. Kelimeler uzman onayı, yasal metinler hukukçu onayı bekliyor. Gerçek cihaz denemesi yapılmadı.

## Nasıl çalışır

1. Sınavını, tarihini ve günlük hedefini seç. Hesap gerekmez.
2. Kartı sağa kaydır: **biliyorum**. Sola: **bilmiyorum**, yarın yeniden gelir. Yukarı: **favori**.
3. Uygulama "biliyorum" dediğin kelimeyi ara sıra sorar. Yanılırsan kelime yarın geri gelir.
4. Aralıklı tekrar yöntemi ([FSRS](https://github.com/open-spaced-repetition)) her kelimeyi unutmaya yaklaştığın gün getirir.

## Özellikler

- **Öğrenme:** Türkçe anlam, okunuş, telaffuz, örnek cümle ve çevirisi, eş ve zıt anlamlılar
- **Sınav soruları:** öğrendiğin kelimelerle boşluk doldurma ve yakın anlam, 10'ar soru
- **Seviye testi:** 20 soru; bildiğin bölümler sona alınır, hiçbir kelime silinmez
- **Plan:** sınava kalan gün, günlük hedef, son iki hafta yalnız tekrar
- **Motivasyon:** kombo, XP, seviye, seri, 12 ödül
- **Profil:** ad, simge, en uzun seri, 12 haftalık çalışma takvimi
- **Takip:** haftalık çalışma, kelime hazinesi, yaklaşan tekrarlar, seni zorlayan kelimeler
- **Gizlilik:** veriler yalnız telefonda; reklam ve izleme yok; dosyaya yedekle, yeni telefonda geri yükle, istediğin an sil
- **Erişilebilirlik:** %200 yazı boyutu, ekran okuyucu eylemleri, hareketi azaltma, koyu görünüm

Katlanır telefon açıkken ekran, menteşenin iki yanında iki sütuna bölünür:

![iPhone Duo ve Galaxy Z Fold için iki sütunlu düzen](docs/ekran/katlanir.png)

## Çalıştır

[Flutter](https://docs.flutter.dev/get-started/install) 3.50.4 gerekir. iOS için Xcode, Android için Android Studio da kurulu olmalı.

```sh
git clone https://github.com/aysenurgil/dil-sinavi-hazirlik.git
cd dil-sinavi-hazirlik/app
flutter pub get
flutter run
```

## Sına

| Ne | Komut |
|---|---|
| Uygulama | `cd app && flutter test --exclude-tags shots` |
| Gerçek telefonda veya emülatörde | `cd app && flutter test integration_test -d CİHAZ` |
| Kelime tabloları | `python3 content/build.py` |
| Yasal ve destek sayfaları | `python3 web/build.py` |
| Tasarım kaynağı | `python3 design/build.py && node design/check.js` |
| Sunucu kuralları (sonraki faz) | `cd supabase/tests && npm ci && npm test` |

## Klasörler

| Klasör | İçerik |
|---|---|
| `app/` | Flutter uygulaması. `lib/logic` kurallar, `lib/data` kayıtlar, `lib/screens` ekranlar |
| `content/` | Ortak akademik ve sağlık kelimeleri, denetim betiği |
| `design/` | Onaylı tasarımın kaynağı |
| `docs/` | Araştırma, yayın adımları, sunucu fazı |
| `store/`, `web/` | Mağaza metinleri, yasal sayfalar |
| `supabase/` | Sunucu fazı için hazır şema. Uygulama şu an sunucuya **bağlanmaz** |

## Yol haritası

- [x] Tasarım, uygulama, çevrimdışı öğrenme, testler
- [ ] Gerçek cihaz denemesi ve hız ölçümü
- [ ] Kelimelerin uzman onayı
- [ ] Beta, ardından App Store ve Google Play
- [ ] Sunucu: hesap, yedekleme, lig, Premium

Ayrıntı: [Yapılacaklar](yapılacak.md) · [PLAN.md](PLAN.md) · [Araştırma](docs/arastirma.md) · [Yayın adımları](docs/yayin.md) · [Güvenlik](SECURITY.md)

## Haklar

Tüm hakları saklıdır. Sınav adları sahiplerine aittir; bu proje ÖSYM, ETS, Pearson, British Council, IDP veya Cambridge ile bağlantılı değildir.
