# Yayın adımları

Mağaza kurallarının kaynaklı listesi: [PLAN.md, bölüm 12](../PLAN.md#12-mağaza-şartları). Başvurudan hemen önce yeniden kontrol et.

## Bir kez

1. **Kelimeler:** Uzman onayladıkça kelimeyi `content/reviewed.txt` dosyasına yaz. Kapı: `python3 content/build.py --release`.
2. **Metinler:** `app/assets/legal/` içindeki `[yayından önce eklenecek: ...]` yerlerini doldur, hukukçuya göster, "Taslak" satırlarını sil. Kapı: `python3 web/build.py --release`.
3. **Web:** Depo ayarlarında Pages kaynağını GitHub Actions yap, "Web pages" işini elle çalıştır.
4. **GitHub:** `main` için dal koruması, secret scanning, push protection ve private vulnerability reporting aç.
5. **Android imzası:** `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`. Dosyayı depo dışında sakla ve yedekle. `app/android/key.properties.example` dosyasını `key.properties` olarak kopyalayıp doldur.
6. **iOS imzası:** `app/ios/Runner.xcworkspace` dosyasını Xcode'da aç, Signing & Capabilities altında takımını seç.

## Her sürüm

1. `app/pubspec.yaml` içinde sürümü ve yapı numarasını artır.
2. CI yeşil olsun.
3. Gerçek cihazda dene: bir tur, uçak modu, bildirim, ses, koyu görünüm, en büyük yazı, VoiceOver veya TalkBack, katlama ve açma.
4. `flutter run --profile` ile kare sürelerini PLAN.md bölüm 9 hedefleriyle karşılaştır.
5. `flutter build appbundle --release` ve `flutter build ipa --release`.
6. Android'de kademeli, iOS'ta aşamalı yayınla.

## Mağaza beyanları (sunucusuz sürüm)

| Soru | Yanıt |
|---|---|
| Toplanan veri | Yok |
| İzleme, reklam | Yok |
| Hesap | Yok |
| Uygulama içi satın alma | Yok |
| Şifreleme | Yalnız muaf kullanım (`ITSAppUsesNonExemptEncryption` false) |
| Hedef kitle | 18+ |

Uygulama paketinde Supabase ve RevenueCat kitaplıkları bulunur ama anahtarsız derlemede başlatılmaz. Mağaza formunu doldururken kitaplıkların kendi bildirimlerini de kontrol et.
