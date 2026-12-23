# Yapılacaklar (senin adımların)

Kodla çözülemeyen, hesap, onay veya gerçek telefon isteyen işler. Sırayla git; her bölüm bir sonrakini açar. Bitirdiğini `[x]` yap.

Sunucu, hesap, lig ve Premium burada yok; sonraki faz. Bkz. [docs/sunucu-fazi/README.md](docs/sunucu-fazi/README.md).

## 1. Hemen

- [ ] **Premium kelimeleri yedekle.** `content/premium/` klasörü yalnız bu Mac'te; GitHub'da bilerek yok. Bir diske veya özel bir depoya kopyala.
- [ ] **Dalı eşle.** Terminalde bir kez: `cd ~/dil-sinavi-hazirlik && git branch -u origin/main`
- [ ] **GitHub hesabında iki adımlı doğrulamayı aç.**
- [ ] **Depo ayarları** (github.com, depo, Settings):
  - Branches: `main` için koruma kuralı; `checks`, `app`, `android`, `ios` işleri zorunlu
  - Advanced Security: Secret scanning, Push protection, Private vulnerability reporting

## 2. Karar ver

- [ ] **İsim:** [TÜRKPATENT](https://www.turkpatent.gov.tr) marka araştırmasında "Dil Sınavı Hazırlık" ara. Ad tanımlayıcı olduğu için koruması zayıf olabilir; şüphede marka vekiline sor.
- [ ] **Uygulama kimliği:** `app.dilsinavihazirlik`. İlk mağaza yüklemesinden sonra **değiştirilemez**. Değişecekse şimdi söyle.
- [ ] **Hesap türü:** bireysel mi, şirket mi? Bireysel Google Play hesabında en az 12 kişiyle kesintisiz 14 gün kapalı test şartı var.
- [ ] **Fen ve sosyal setleri** (300 satır): ücretsiz eklensin mi, Premium'u mu beklesin? Şu an uygulamada yok.
- [ ] **Destek e-postası:** herkese görünecek. Kişisel adresin yerine ayrı bir adres aç.

## 3. Kelimeleri onaylat

1.167 kelimenin hiçbiri henüz onaylı değil. Yanlış anlam, uygulamanın en büyük riski.

- [ ] Denetçi bul: akademik İngilizce için bir dil uzmanı, sağlık seti için ayrıca sağlık alanından biri.
- [ ] Dosyaları ver: `content/free/*.tsv` ve `content/premium/*.tsv`. Excel, Numbers veya Google E-Tablolar ile açılır.
- [ ] Her satırda bakılacaklar: Türkçe anlam, tür, okunuş, örnek cümle, çeviri, eş ve zıt anlam. Prova soruları örnek cümle ve eş anlamlılardan üretilir; buradaki hata soruya da geçer.
- [ ] Onaylanan kelimeleri `content/reviewed.txt` dosyasına yaz.
- [ ] Kontrol: `python3 content/build.py --release` hata vermemeli.

## 4. Yasal metinler

- [ ] `app/assets/legal/` içindeki boşlukları doldur:

| Dosya | Eksik |
|---|---|
| `gizlilik.md` | Tarih, destek e-postası |
| `kosullar.md` | Tarih, satıcı adı ve adresi, destek e-postası |
| `destek.md` | Destek e-postası |

- [ ] Metinleri bir hukukçuya göster, sonra "Taslak" satırlarını sil. `aydinlatma.md` sunucu fazında gerekecek, şimdi dokunma.
- [ ] Kontrol: `python3 web/build.py --release` hata vermemeli.
- [ ] Sayfaları yayınla: Settings, Pages, Source: GitHub Actions. Sonra Actions, "Web pages", Run workflow. Mağazalar gizlilik sayfasının adresini ister.

## 5. Gerçek telefonda dene

- [ ] Mac'e Xcode (App Store) ve [Android Studio](https://developer.android.com/studio) kur.
- [ ] Telefonu bağla: `cd ~/dil-sinavi-hazirlik/app && ~/development/flutter/bin/flutter run --release`
- [ ] Şunları dene:
  - Bir tur bitir; uygulamayı kapatıp aç, ilerleme duruyor mu
  - Uçak modunda çalışıyor mu
  - Telaffuz sesi geliyor mu
  - Yedek al, başka bir telefonda geri yükle (dosya seçici gerçek cihazda hiç denenmedi)
  - Günlük hatırlatmayı birkaç dakika sonraya kur, geliyor mu
  - Koyu görünüm, en büyük yazı boyutu, VoiceOver veya TalkBack
  - Katlanır telefonda aç, kapat, tur ortasında katla
  - Eski veya ucuz bir Android'de akıcı mı
- [ ] 5-8 kişiye kullandır, takıldıkları yeri not al.

## 6. Mağaza hesapları ve imza

- [ ] [Apple Developer Program](https://developer.apple.com/programs/): yıllık 99 USD
- [ ] [Google Play Console](https://play.google.com/console/signup): tek sefer 25 USD, 18 yaş üstü
- [ ] **Android imza anahtarını** oluştur ve yedekle; komut [docs/yayin.md](docs/yayin.md) içinde. Anahtarı ve parolasını kimseyle paylaşma, GitHub'a koyma.
- [ ] **iOS imzası:** `app/ios/Runner.xcworkspace` dosyasını Xcode'da aç, Signing & Capabilities altında takımını seç.

## 7. Mağaza sayfaları

- [ ] Ad, açıklama, anahtar kelimeler: [store/metinler.md](store/metinler.md) dosyasından kopyala, bir kez oku.
- [ ] İkon ve öne çıkan görsel hazır: `store/` klasörü.
- [ ] Ekran görüntülerini gerçek cihazdan veya simülatörden al. Ölçüler: [PLAN.md, bölüm 12](PLAN.md#12-mağaza-şartları).
- [ ] Veri beyanı, yaş anketi, içerik derecelendirmesi: yanıtlar [docs/yayin.md](docs/yayin.md) içinde.

## 8. Test ve yayın

- [ ] TestFlight (iOS) ve Play kapalı testi (Android). Bireysel hesapta 20 kişi davet et, 12'nin altına düşmesin.
- [ ] Hataları bana ilet, düzelteyim.
- [ ] Yayınla: Android'de %5 ile başla, iOS'ta aşamalı yayını seç.
