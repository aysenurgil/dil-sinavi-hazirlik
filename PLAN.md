# Dil Sınavı Hazırlık: uçtan uca ürün planı

Sürüm 2, 23 Aralık 2026. Araştırmanın dayanakları: [docs/arastirma.md](docs/arastirma.md).

İçindekiler: [1 Özet](#1-özet) · [2 Kullanıcı](#2-kullanıcı) · [3 Ekranlar](#3-ekranlar) · [4 Öğrenme](#4-öğrenme-motoru) · [5 Oyunlaştırma](#5-oyunlaştırma) · [6 Tasarım](#6-tasarım-sistemi) · [7 Mimari](#7-mimari) · [8 İçerik](#8-içerik-üretimi) · [9 Performans](#9-performans) · [10 Güvenlik](#10-güvenlik) · [11 Gizlilik](#11-gizlilik-ve-kvkk) · [12 Mağaza şartları](#12-mağaza-şartları) · [13 Gelir](#13-gelir-modeli) · [14 Ölçüm](#14-ölçüm) · [15 Fazlar](#15-fazlar) · [16 Riskler](#16-riskler) · [17 Kararlar](#17-senin-vereceğin-kararlar)

> **Karar, 23 Aralık 2026: Supabase şimdilik bağlanmıyor, backend sonra yapılacak.**
> İlk sürüm bütünüyle telefonda çalışır. Hesap, yedekleme, lig ve Premium [Faz S](#faz-s-sunucu-sonraya-bırakıldı) içinde bekler; bu özellikler uygulamada görünmez, kodu ve testleri hazırdır.

## 1. Özet

**Vaat:** Sınavına ait akademik kelimeleri günde birkaç dakikada öğren ve gerçekten bildiğini kanıtla.

**Fark:** Kaydırma, FSRS, lig ve seri rakiplerde de var. Uygulama üç şeyle ayrılır:

1. YÖKDİL Sağlık, Fen ve Sosyal için ayrı, uzman denetimli kelime setleri.
2. "Biliyorum" dediğin kelimeyi ara sıra sınayan hızlı kontrol.
3. Apple kalitesinde görünüm ve katlanır telefonlarda gerçek iki sütunlu düzen.

**Temel kararlar**

| Konu | Karar | Neden |
|---|---|---|
| İlk içerik | YÖKDİL Sağlık | Alan bilgisi sende; dar ve derin başlamak rakipten ayırır |
| Uygulama | Flutter, tek kod tabanı | iOS ve Android birlikte; FSRS paketi hazır |
| Cam efekti | Yalnız gezinme ve denetimlerde gerçek cam; içerikte buzlu yüzey | Apple içerikte Liquid Glass kullanılmamasını istiyor; ayrıca kare hızını korur |
| Sunucu | Şimdilik yok. Sonra Supabase, Frankfurt | Önce uygulama; Türkiye bölgesi yok |
| Çalışma biçimi | Önce çevrimdışı | Kart her zaman anında açılır |
| XP | Şimdi telefonda; lig açılınca sunucu yeniden hesaplar | Lig hilesini keser |

**İlk sürümde yok:** arkadaş ekleme, sohbet, düello, yapay zekâ, reklam, web sürümü, kullanıcıya özel liste.

## 2. Kullanıcı

| Kişi | Durum | İhtiyaç |
|---|---|---|
| Doktora adayı hemşire | Vardiyalı çalışıyor, YÖKDİL Sağlık'a giriyor | Kısa oturum, alan kelimesi, çevrimdışı kullanım |
| Araştırma görevlisi | Belli bir puana ihtiyacı var | Sınav tarihine göre plan |
| Lisans mezunu | TOEFL veya PTE hazırlığı | Sınava göre filtre (sonraki faz) |

Bunlar varsayım. Faz 1'de 5-8 kişiyle görüşülerek sınanacak.

## 3. Ekranlar

Alt menü: Bugün, Kartlar, Özet, Profil. Lig, sunucu fazında eklenir. Aşağıda (S) işaretli olanlar sunucu fazındadır.

| Ekran | İçerik | Boş, hata ve çevrimdışı hâli |
|---|---|---|
| Karşılama | Sınav seçimi, sınav tarihi, günlük hedef; hemen ilk kart | Tarih yoksa "Henüz belli değil" |
| Giriş (S) | E-posta kodu; hesap hep isteğe bağlı | Kod gelmedi, yanlış kod, çok deneme |
| Bugün | Hedef halkası, sınava kalan gün, günün kelimesi, zayıf kelimeler | İlk gün: tek büyük "Başla" kartı |
| Kart | Kaydırma, çevirme, ses, kombo, ilerleme | Tekrar bitti: "Bugünlük tamam", istersen yeni kelime |
| Hızlı kontrol | Üç seçenek, anında geri bildirim | Yanlışta doğru yanıt ve örnek cümle |
| Tur sonu | XP, bilinen, en iyi kombo, seri | Çevrimdışı: "XP bağlanınca eklenecek" |
| Özet | Haftalık çalışma, kelime hazinesi, yaklaşan tekrarlar | 3 günden az veri: örnek grafik yerine açıklama |
| Lig (S) | Sıralama, yükselme çizgisi, kalan gün | Hesapsız: lig için giriş gerekir |
| Profil | Ad, simge, seviye, çalışma takvimi, ödüller, ayarlar. (S) Premium | |
| Kelime ayrıntısı | Anlam, telaffuz, örnek, eş ve zıt anlam, "Hata bildir" | |
| Kelime listesi | Arama; favori, zayıf, kalıcı filtreleri | Sonuç yok: filtreyi temizle |
| Premium (S) | Süre, tam fiyat, geri yükle, koşullar, kapat düğmesi | Mağazaya ulaşılamıyor |
| Ayarlar | Hatırlatma, titreşim, günlük hedef. Hareket ve saydamlık telefon ayarını izler | |
| Verilerim | Yedek al, geri yükle, sil. (S) Çıkış, **hesabımı sil** | Silme: ne silinir, onay, tamamlandı bilgisi |
| Yasal | Gizlilik, koşullar, aydınlatma metni, içerik lisansları | |

**Ana akış:** Aç, "Devam et", kart, kaydır, hızlı kontrol, tur sonu. Uygulama açıldıktan sonra ilk karta tek dokunuş.

**Widget:** İlk sürümde yok, Faz 8'de.

## 4. Öğrenme motoru

**Hareketler**

| Hareket | Anlam | FSRS puanı |
|---|---|---|
| Sağa | Biliyorum | Good |
| Sola | Bilmiyorum | Again |
| Yukarı | Favoriye ekle, kart destenin sonuna gider | Puan yok |
| Dokun | Kartı çevir | Yok |

- Eşik: genişliğin %24'ü veya yeterli fırlatma hızı. Altında kart yaylanarak döner.
- Son kaydırma 5 saniye geri alınabilir.
- Her hareketin düğme karşılığı var.

**Hızlı kontrol:** Başlangıçta her dördüncü "Biliyorum" sınanır. Son 20 kontrolde doğruluk %90 üstündeyse sıklık sekizde bire iner, %70 altındaysa ikide bire çıkar. Yanlış yanıt "Again" sayılır. Çeldiriciler aynı türden ve aynı setten seçilir.

**Tekrar:** FSRS cihazda çalışır, hedef hatırlama 0,90. Tekrarı gelen kart her zaman yeni karttan önce gelir. Kişisel ağırlık ayarı ilk sürümde yok.

**Günlük hedef:** Hızı kullanıcının hedefi (10, 20, 30, 50) belirler: önce tekrarı gelenler, kalan yere yeni kelime. Son 14 gün yalnız tekrar. Uygulama sınava kadar yaklaşık kaç yeni kelime görüleceğini söyler; bu tahmin benzetimli çalışmayla ayarlandı (`app/test/pace_test.dart`). Kolay ve temel kelimeler önce gelir; bu sıra bizim yargımız, sınav sıklığı ölçümü değil.

**Zayıf kelime:** Son 30 günde en az 3 kez "Again" alan veya FSRS zorluğu 8 ve üstü olup en az 3 kez unutulan kart. Art arda 3 doğruda listeden çıkar.

## 5. Oyunlaştırma

Puanlar motivasyon içindir; öğrenmeyi tekrar motoru sağlar. Bu yüzden hiçbir ödül tekrarı atlamayı kârlı yapmaz.

| Öğe | Kural |
|---|---|
| XP | Bilinen 10, bilinmeyen 2. Aynı kelime günde bir kez kazandırır. Günlük tavan 1.000 |
| Kombo | 3'te x2, 5'te x3, 10'da x5. "Bilmiyorum" sıfırlar |
| Seri | Günlük hedef tamamlanınca 1 artar. Haftada 1 ücretsiz dondurma. Gün sınırı kullanıcının saat dilimi |
| Seviye | Bir sonraki seviye için `1000 + 250 x seviye` XP |
| Lig | Bronz, Gümüş, Altın, Elmas. 30 kişilik gruplar, pazartesi başlar. İlk 3 çıkar, son 5 düşer. Lig istemeyen kapatabilir |
| Rozet | 12 ödül: 7, 30, 100 gün; 100, 500, 1.000 kelime; 10 ve 25 kombo; provada tam puan; tam hafta; 100 kalıcı kelime; set uzmanı (kalıcı oranı %90) |

**Yapılmayacaklar:** suçlayan bildirim, sahte geri sayım, para ile seri satma, rastgele ödül kutusu.

**Bildirim:** İzin ilk tur bitince istenir. Günde en çok 1; kullanıcı saatini seçer. 7 gün açılmazsa haftada bire iner.

## 6. Tasarım sistemi

Tıklanabilir tasarım: `design/` klasörü.

**Yön:** Apple'ın kendi uygulamaları gibi: buzlu açık zemin, büyük başlık, tek vurgu rengi, az öğe.

**Renk**

| Ad | Açık | Koyu | Kullanım |
|---|---|---|---|
| Zemin | `#E9F0F7` | `#0A111C` | Bulanık buz yüzeyleri |
| Metin | `#0B1524` | `#F3F7FC` | Ana metin |
| İkincil metin | `#4E5C6C` | `#A9B7C8` | Açıklama |
| Mavi | `#1E6EF4` | `#5CB8FF` | İlerleme, seçili öğe |
| Ana düğme | `#1E6EF4` | `#1E6EF4` | Ekranda en çok bir tane |
| Tekrar | `#C2410C` | `#FF8A5C` | Bilinmeyen kelimenin işareti |

Renk tek başına bilgi taşımaz; doğru ve yanlışın yanında işaret bulunur. Uygulama telefonun açık veya koyu ayarını izler.

**Yazı:** iOS'ta SF Pro, Android'de Roboto. Apple ölçeği: 34 büyük başlık, 22 başlık, 17 gövde, 15 alt başlık, 13 dipnot. Sistem yazı boyutu %200'e kadar desteklenir; kart metni sığmazsa kart içinde kayar.

**Boşluk ve köşe:** 4 px ızgara. Köşe 20, 28, 34, 40; iç köşe = dış köşe - iç boşluk. Dokunma alanı en az 44 pt (iOS), 48 dp (Android).

**Cam katmanları**

| Katman | Malzeme | Nerede |
|---|---|---|
| 0 | Bulanık buz zemini (tek resim, önceden çizilmiş) | Zemin |
| 1 | Buzlu yüzey | Kelime kartı, listeler, grafikler |
| 2 | Gerçek cam | Menü, üst düğmeler, yanıt düğmeleri, alt sayfa |

Cam üstüne cam konmaz. Aynı anda en fazla 3 gerçek cam yüzey. "Saydamlığı Azalt" açıksa hepsi düz renge döner.

**Hareket**

| Olay | Süre | Not |
|---|---|---|
| Düğme basışı | 120 ms | Yay, ölçek 0,95 |
| Menüler arası geçiş | 340 ms | Yeni ekran bulunduğu yönden kayar; telefonda yatay, katlanırda dikey. Zemin sabit kalır |
| Kartların belirmesi | 380 ms | Sırayla, 45 ms arayla yükselir |
| Tur ve prova açılışı | 380 ms | Alttan büyüyerek gelir; kart kaydırmayla çakışmaz |
| Soru değişimi | 340 ms | Yana kayar |
| Kart çevirme | 420 ms | |
| Kart fırlatma | 260 ms | |
| Menü merceği | 420 ms | Yay; seçili simge hafif büyür |
| Kombo | 400 ms | Yalnız 3, 5 ve 10'da titreşim |
| Kutlama | 2,6 sn | Hedef tamamlanınca veya provada tam puanda buz kristalleri; düğmeleri engellemez |

"Hareketi Azalt" açıkken bu hareketlerin hepsi kapanır. Kod: `app/lib/ui/motion.dart`.

**Titreşim ve ses:** Eşik geçilince hafif, doğruda başarı, yanlışta yumuşak. İlk sürümde ses efekti yok, yalnız kelime telaffuzu var.

**Erişilebilirlik:** Metin kontrastı en az 4,5:1. Ekran okuyucuda kart için "Biliyorum, Bilmiyorum, Çevir, Dinle" eylemleri. İngilizce kelime İngilizce sesle okunur. Tek elle kullanım.

**Katlanır telefon**

| Durum | Düzen |
|---|---|
| Kapalı | Tek sütun, alt menü |
| Açık | İki sütun, yan menü. Menteşenin iki yanında 12 pt boşluk; üstüne metin veya düğme gelmez |
| Yarı açık | Üstte kart, altta düğmeler |
| Açma veya kapama | Aynı kart, aynı yüz, aynı kombo sürer |

Karar cihaz adına göre değil, pencere genişliğine göre verilir: 840 dp ve üstü iki sütun. iPad ve bölünmüş ekran da bu kuralla çözülür. iPhone Duo'nun nokta ölçüsü (951 x 669 iç, 466 x 678 dış) Apple'ın ekran görüntüsü boyutlarından çıkarıldı; simülatörde doğrulanacak.

## 7. Mimari

```
Bugün:     ekranlar -> Store (tek doğruluk kaynağı) -> SQLite, yalnız telefonda
Faz S:     Store -> Cloud arayüzü -> Supabase (Auth, Postgres + RLS)
           Store -> Shop arayüzü  -> RevenueCat -> webhook -> entitlements
```

| İş | Seçim | Neden |
|---|---|---|
| Durum yönetimi | Flutter'ın `ChangeNotifier`'ı | Tek depo yetiyor, ek paket gerekmedi |
| Yerel veri | `sqlite3` | Küçük tablolar; sorgular eşzamanlı ve indeksli |
| Tekrar | `fsrs` (MIT) | |
| Cam | Kendi bileşenlerimiz | Görünüm onaylı tasarımla aynı, dış paket riski yok |
| Bildirim | Telefonda planlanan yerel bildirim | Sunucu gerekmez |
| Abonelik (S) | RevenueCat | |
| Çökme izleme | App Store Connect ve Play Console raporları | Uygulamaya izleme aracı girmez |

**Klasörler**

```
app/lib/logic      kurallar, depo, tur
app/lib/data       kelimeler, SQLite
app/lib/services   telefon, bulut ve mağaza arayüzleri; config.dart açma anahtarları
app/lib/ui         tema, buz zemini, cam, ortak parçalar
app/lib/screens    ekranlar
app/test           mantık, ekran, tempo testleri ve ekran görüntüleri
content/           kelime tabloları ve denetim (premium/ depoya girmez)
supabase/          sunucu fazı: şema, webhook, testler
web/, store/       yasal sayfalar, mağaza metinleri
```

**Eşitleme (S):** Her kaydırma cihazda kaydedilir ve rastgele kimlikli bir olay olarak kuyruğa girer. Bağlantı gelince en çok 200'lük paketler gider. Aynı paket iki kez gitse de XP bir kez yazılır. Kart durumunda en yeni `updated_at` kazanır.

**Veri modeli (S):** `supabase/migrations`

| Tablo | Yazan |
|---|---|
| `decks`, `words`, `deck_words` | Yalnız yönetici |
| `profiles`, `card_states`, `favorites` | Kullanıcı, yalnız kendi satırı |
| `review_events`, `weekly_xp` | Yalnız `submit_reviews` işlevi |
| `entitlements` | Yalnız abonelik webhook'u |

## 8. İçerik üretimi

**Bugün: 1.167 kelime taslağı** (600 ortak akademik, 300 sağlık, 150 fen, 150 sosyal; ortak olanlar bir kez sayıldı). Hiçbiri henüz uzman onayından geçmedi; `python3 content/build.py --release` onaysız kelimeyle yayını durdurur. Hedef: 1.500.

1. Kelime seçimi ve taslak: anlam, tür, telaffuz, özgün örnek cümle, eş ve zıt anlam. Hazır liste kopyalanmadı.
2. Otomatik denetim: boş alan, yinelenen kelime, cümlede kelime geçiyor mu, uzunluk. **Yapıldı.**
3. Alan uzmanı denetimi: anlam doğru mu, cümle doğal mı, tıbben doğru mu. **Bekliyor.** Onaylanan kelime `content/reviewed.txt` dosyasına yazılır.
4. İkinci göz: İngilizce ve Türkçe dil denetimi, telaffuz yazımı.

**Ses:** Önce cihazın sesi. İlk 500 kelime için sonradan insan kaydı.

**Kalite hedefi:** 1.000 kartta en çok 2 onaylanmış hata; bildirilen hata 72 saatte düzeltilir.

## 9. Performans

Hedefler yayın engelidir; yayın derlemesinde ve gerçek cihazda ölçülür.

| Ölçü | Hedef |
|---|---|
| Kare süresi, 120 Hz | %99'u 8 ms altında |
| Kare süresi, 60 Hz orta segment Android | %99'u 16 ms altında |
| Soğuk açılış, ilk kart görünür | iPhone 1,5 sn, orta segment Android 2,5 sn |
| Kaydırmadan sonraki karta | 100 ms altı |
| Bellek | 250 MB altı |
| İndirme boyutu | 60 MB altı |
| Kilitlenmesiz oturum | %99,8 |
| 15 dakikalık çalışma pil tüketimi | %3 altı |

**Nasıl**

- Buz zemini tek resim olarak bir kez çizilir, canlı bulanıklık uygulanmaz. Zemin hareket etmez.
- Canlı bulanıklık yalnız menü çubuğunda; ekranda en çok bir tane.
- Ekranların tekrar tekrar sorduğu sayılar veri değişene kadar saklanır (`Store._keep`). İki yıllık veriyle açılışı ve okumayı `logic_test.dart` sınar.
- Sürüklemede yalnız kartın dönüşümü güncellenir, ekran yeniden kurulmaz.
- Aynı anda en çok bir gerçek kart ve arkasında bir boş yüzey çizilir.
- Kart sürüklenirken `Opacity` ve `saveLayer` yok; ekran geçişleri kısa süre solma kullanır, gerçek cihazda ölçülecek. Köşeler kırpma yerine kenarlıkla yuvarlanır.
- Sistemde yüksek kontrast açıksa cam düz yüzeye döner. Kare süreleri izlenir: 120 karenin dörtte biri 20 ms'yi aşarsa bulanıklık, gölge ve geçişler kendiliğinden kapanır (`ui/quality.dart`). Ayarlar > Sade görünüm ile elle de seçilir; kullanıcının seçimi hiç değiştirilmez.
- 29 telefon, katlanır ve tablet ölçüsü çentik paylarıyla, dik ve yatay sınanır (`devices_test.dart`). CI uygulamayı Android 7 ve 15 emülatöründe, küçük ve büyük iPhone simülatöründe açıp kullanır (`integration_test/`). Akıcılık ölçümü yine gerçek telefon ister.
- Büyük veri okuma ve JSON çözme ayrı isolate'te.
- Veritabanı: `due`, `received_at` ve lig sıralaması indeksli. Sorgu hedefi p95 100 ms altı. Yayından önce k6 yük testi.

## 10. Güvenlik

Ölçüt: OWASP MASVS'nin sekiz grubu. Bugünkü sürüm ağ bağlantısı kurmaz ve kişisel veri toplamaz; aşağıdaki sunucu önlemleri Faz S içindir.

| Tehdit | Önlem | Durum |
|---|---|---|
| Başkasının verisini okuma | Her tabloda RLS | Yazıldı, testten geçti |
| Sahte XP | XP'yi sunucu hesaplar, günlük tavan, tekrar koruması | Yazıldı, testten geçti |
| Premium'u atlatma | Hak yalnız sunucuda; premium kelime RLS ile kapalı | Yazıldı, testten geçti |
| Taslak içeriğin sızması | Yalnız `published` okunur | Yazıldı, testten geçti |
| Ligden kimlik sızması | Yalnız takma ad, XP ve sıra döner | Yazıldı, testten geçti |
| Silinen hesabın verisi kalması | Zincirleme silme | Yazıldı, testten geçti |
| Tüm kelimelerin toplu çekilmesi | Set indirme sınırı, sayfa sınırı, izleme | Faz S |
| Hesap ele geçirme | Parola yok: tek kullanımlık e-posta kodu; hız sınırı ve CAPTCHA | Faz S |
| Oturum çalınması | Anahtarlar Keychain ve Keystore'da | Yazıldı, Faz S'de açılır |
| Ağ dinleme | Yalnız TLS; Android'de şifresiz trafik kapalı | Yapıldı |
| Sahte abonelik bildirimi | Webhook gizli anahtarı sabit sürede karşılaştırılır, yinelenen olay atılır | Yazıldı, testten geçti |
| Uygunsuz takma ad | Ad yazılamaz, sunucu üretir | Yazıldı, testten geçti |
| Zararlı bağımlılık | Sürüm kilidi, Dependabot | Yapıldı |
| Depoya sır sızması | GitHub secret scanning ve push protection, `.env` dışarıda, CI taraması | Dosyalar hazır; GitHub ayarı senin adımın |
| Yönetici hesabı | GitHub, Supabase, Apple, Google için iki adımlı doğrulama | Senin adımın |

**Kurallar**

- Uygulamada yalnız herkese açık anahtar bulunur. `service_role` anahtarı yalnız Edge Function içinde.
- Yeni tablo RLS'siz eklenemez; CI bunu denetler.
- `security definer` işlevlerde boş `search_path` ve `auth.uid()` denetimi zorunlu.
- Kayıtlarda e-posta, anahtar ve takma ad yazılmaz.
- Günlük yedek; üç ayda bir geri yükleme denemesi.
- Güvenlik bildirimi için `SECURITY.md` ve iletişim adresi.
- Kök erişimli cihaz engellenmez; güvenlik zaten sunucudadır.

**Sınır:** Testler gömülü Postgres'te, Supabase'in kimlik katmanı taklit edilerek yapıldı. Gerçek projede Security Advisor ve aynı testler yeniden koşacak.

## 11. Gizlilik ve KVKK

**Bugünkü sürüm:** Hiçbir veri toplanmaz; mağaza beyanı "veri toplanmıyor". Aşağıdaki tablo Faz S açılınca geçerlidir; o fazın metin taslakları `docs/sunucu-fazi/` içinde.

| Veri | Neden | Süre |
|---|---|---|
| E-posta veya Apple/Google kimliği | Hesap | Hesap silinene kadar |
| Takma ad | Lig | Hesap silinene kadar |
| Çalışma olayları | Tekrar ve istatistik | Hesap silinene kadar |
| Sınav seçimi ve tarihi | Plan | Hesap silinene kadar |
| Bildirim anahtarı | Bildirim | Çıkışta silinir |
| Hata kaydı | Düzeltme | 90 gün |

Toplanmaz: konum, rehber, reklam kimliği, gerçek ad, sağlık verisi. YÖKDİL Sağlık seçimi yalnızca sınav alanıdır.

- Aydınlatma metni hesap açmadan önce gösterilir; açık rıza metninden ayrıdır.
- Sunucu yurt dışında olduğu için KVKK aktarım kuralları geçerlidir. Kaynaklar, standart sözleşmenin imzadan sonra 5 iş günü içinde Kurum'a bildirildiğini yazıyor ([KVKK](https://www.kvkk.gov.tr/Icerik/7929/Standart-Sozlesmeler)). **Hangi yolun uygun olduğunu bir KVKK hukukçusu belirlemeli.**
- VERBİS kaydı gerekip gerekmediği hukukçuya sorulacak.
- Analitik kapatılabilir. Reklam ve takip olmadığı için iOS izleme izni istenmez.
- Hedef yaş 18+. 13 yaş altı hedeflenmez.

## 12. Mağaza şartları

Kontrol tarihi 23 Aralık 2026. Şartlar değişir; başvurudan hemen önce yeniden bakılacak. Hiçbir plan onayı garanti edemez, karar mağazalarındır.

(S) işaretliler sunucu fazında gerekir.

### Apple App Store

- [ ] Geliştirici üyeliği, yıllık 99 USD ([kaynak](https://developer.apple.com/programs/whats-included/))
- [ ] Xcode 26 veya üstü ve iOS 26 SDK; en düşük hedef iOS 13 ([kaynak](https://developer.apple.com/news/upcoming-requirements/)). Biz iPhone Duo için Xcode 27.1 kullanacağız
- [x] Üçüncü taraf girişi yok, yalnız e-posta kodu planlı; bu yüzden Apple ile Giriş zorunluluğu (4.8) doğmaz
- [x] Hesap gerektirmeyen özellikler girişsiz çalışır (5.1.1). (S) Hesap uygulama içinden silinir
- [ ] (S) İnceleme için demo hesabı, açık sunucu, görünür ve çalışan abonelikler (2.1)
- [ ] Ad en çok 30 karakter; ekran görüntüleri uygulamayı kullanımda gösterir, kişiler kurgusaldır (2.3)
- [ ] (S) Dijital içerik yalnız uygulama içi satın almayla açılır (3.1.1)
- [ ] (S) Satın alma ekranında: ad, süre, içerik, tam yenileme fiyatı, geri yükleme, koşullar ve gizlilik bağlantısı ([kaynak](https://developer.apple.com/app-store/subscriptions/))
- [ ] (S) Ücretsiz deneme varsa süresi ve sonrasında alınacak tutar
- [x] Pazarlama bildirimi yok; yalnız kullanıcının açtığı günlük hatırlatma
- [x] Kullanıcı başkasına görünen hiçbir metin yazamaz; takma ad üretilir
- [ ] (S) Verinin gittiği üçüncü taraflar açıklanır (5.1.2). Bugün veri hiçbir yere gitmez
- [ ] Apple'la ilişkili izlenimi verilmez; tasarım Apple uygulamasını taklit etmez (5.2). **"Apple yapmış gibi" kalite hedefidir, pazarlama metninde geçmez**
- [x] ÖSYM, IELTS, TOEFL ve PTE markaları onaylı veya ortak gibi gösterilmez; "bağımsızdır" notu eklenir
- [ ] Gizlilik bildirimi yazıldı; paketlerin kendi bildirimleri arşivde kontrol edilecek ([kaynak](https://developer.apple.com/support/third-party-SDK-requirements/))
- [ ] App Privacy yanıtları gerçek veriyle aynı
- [ ] Yaş anketi yeni sürümüyle doldurulur
- [ ] Ekran görüntüleri ([kaynak](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)): iPhone 1206 x 2622; iPad 13 inç 2064 x 2752; iPhone Duo dış 1398 x 2034, iç 2007 x 2853. Duo görüntüleri iOS 27.1 SDK'sıyla derlenen uygulamalarda Nisan 2027'den itibaren zorunlu görünüyor

### Google Play

- [ ] Geliştirici hesabı, tek sefer 25 USD, 18 yaş üstü ([kaynak](https://support.google.com/googleplay/android-developer/answer/6112435))
- [ ] Kişisel hesapta kapalı test: **en az 12 kişi, kesintisiz 14 gün**; ardından üretim başvurusu, inceleme genelde 7 gün veya daha kısa ([kaynak](https://support.google.com/googleplay/android-developer/answer/14151465))
- [x] Hedef API 36 ([kaynak](https://support.google.com/googleplay/android-developer/answer/11926878))
- [x] 16 KB bellek sayfası desteği; 1 Şubat 2027'den sonra desteklemeyen güncelleme yayınlanamaz ([kaynak](https://developer.android.com/guide/practices/page-sizes))
- [ ] (S) Hesap silme: uygulama içi yol **ve** web bağlantısı ([kaynak](https://support.google.com/googleplay/android-developer/answer/13327111))
- [ ] Data safety formu, SDK'ların topladığı veri dahil; gizlilik politikası bağlantısı ([kaynak](https://support.google.com/googleplay/android-developer/answer/10787469))
- [ ] (S) Abonelik: dönem, otomatik yenileme, toplam fiyat, uygulamanın aboneliksiz kullanılabildiği, kolay iptal, kapatma düğmesi ([kaynak](https://support.google.com/googleplay/android-developer/answer/9900533)). Yıllık planda yalnız aylık karşılık göstermek ihlal sayılır
- [ ] Hedef kitle beyanı: 18+ ([kaynak](https://support.google.com/googleplay/android-developer/answer/9893335))
- [ ] İçerik derecelendirme anketi ve giriş bilgisi
- [ ] Görseller ([kaynak](https://support.google.com/googleplay/android-developer/answer/9866151)): simge 512 x 512; öne çıkan görsel 1024 x 500; telefon 2-8; katlanır 3-8 (iç ekran 1:1 ve 4:3, dış ekran dikey); kısa açıklama 80 karakter
- [ ] Uyarlanabilir kalite en az 3. düzey, hedefimiz 2. düzey ([kaynak](https://developer.android.com/docs/quality-guidelines/large-screen-app-quality)). 802 x 802 dp ve 1024 x 768 dp katlanırlarda test

### Ortak web sayfaları

Gizlilik politikası, kullanım koşulları, destek, hesap silme, içerik lisansları. Hepsi yayından önce açık olmalı.

## 13. Gelir modeli

| Ücretsiz | Premium |
|---|---|
| Günde 15 yeni kelime | Sınırsız yeni kelime |
| **Tekrar her zaman sınırsız** | Tüm sınav setleri |
| YÖKDİL Sağlık temel set | Ayrıntılı analiz ve sınav planı |
| Lig, seri, rozet | Zayıf kelime oturumları |

- Tekrar kısıtlanmaz: kısıtlanırsa öğrenme bozulur.
- Test fiyatı: 99-129 TL/ay, 449-599 TL/yıl. Rakiplerin yıllığı 149,99-619,99 TL (Dilci hariç).
- Reklam yok.
- Satın alma ekranı ilk gün gösterilmez; ilk kez üçüncü tamamlanan turda veya sınıra gelince çıkar.

## 14. Ölçüm

**Ana ölçü:** Haftada en az 3 gün tekrarını bitiren kullanıcı sayısı.

| Ölçü | Beta hedefi (varsayım) |
|---|---|
| İlk turu bitirme | %70 |
| 1. gün geri dönüş | %40 |
| 7. gün geri dönüş | %20 |
| Hızlı kontrol doğruluğu | %80 üstü |
| 30 gün sonra hatırlama | %85 üstü |
| Ücretliye geçiş | %3 |

Olay adları: `onboarding_done`, `round_done`, `check_answered`, `paywall_seen`, `purchase`, `account_deleted`. Olaylarda kelime dışında serbest metin yok.

## 15. Fazlar

Her faz çıkış ölçütü sağlanınca biter; tarih değil, kalite kapısı belirler.

İşaretler: `[x]` yazıldı ve testten geçti. `[ ]` açık.

### Faz 0: Temel
- [x] Rakip, sınav, veri lisansı ve mağaza araştırması
- [x] Tasarım: iOS, Android, iPhone Duo, Galaxy Z Fold; onaylandı
- [x] İsim: Dil Sınavı Hazırlık (telefonda "Dil Sınavı")
- [x] Flutter projesi, CI dosyaları, Dependabot, güvenlik bildirimi
- [x] GitHub'da Android ve iOS derlemesi (imzasız; yerelde Xcode ve Android SDK yok)
- [ ] TÜRKPATENT kontrolü, dal koruması, geliştirici hesapları

### Faz 1: Kartlar ve arayüz
- [x] Tema, buz zemini, cam parçaları, açık ve koyu görünüm
- [x] Kaydırma, çevirme, telaffuz, geri alma, kombo
- [x] Katlanır düzen: iki sütun, menteşeden bölünme, yan menü
- [x] Büyük yazı (%200), ekran okuyucu eylemleri, hareketi azalt, klavye
- [ ] Gerçek cihazda kare hızı ölçümü (Bölüm 9)
- [ ] 5-8 kişiyle kullanım testi

### Faz 2: Çevrimdışı öğrenme
- [x] SQLite ve FSRS, hızlı kontrol, zayıf kelime, günlük hedef, sınav sayacı
- [x] Karşılama, Bugün, Özet, kelime listesi ve ayrıntısı
- [x] 1.167 kelimelik taslak içerik ve otomatik denetim
- [ ] Alan uzmanı onayı

### Faz 3: Oyunlaştırma ve hatırlatma
- [x] XP, kombo, seri ve haftalık bir günlük hoşgörü, seviye, rozet
- [x] Yerel günlük hatırlatma; uzun süre açılmazsa seyrekleşir, sonra susar
- [ ] Gerçek cihazda bildirim ve ses denemesi

### Faz 3b: Kalite eklemeleri
- [x] Sınav soruları: boşluk doldurma ve yakın anlam; 10 kelime çalışınca açılır, tekrar planını değiştirmez
- [x] Seviye testi: 5 bölümden 4'er soru; dördü de bilinen bölüm sona alınır, kelime silinmez
- [x] Yedekten geri yükleme: dosyanın her alanı denetlenir, hatalı dosya bütünüyle reddedilir
- [x] Profil: ad, simge, en uzun seri, 12 haftalık takvim, 12 ödül
- [ ] Dosya seçici ve paylaşma, gerçek cihazda

### Faz 4: Verin ve yasal sayfalar
- [x] Yedek al, geri yükle, verimi sil
- [x] Gizlilik, koşullar, kaynaklar, destek: uygulamada ve web sayfası olarak (taslak)
- [ ] Hukukçu onayı ve boş alanlar (e-posta, tarih, satıcı)

### Faz 5: Mağaza hazırlığı
- [x] İkonlar, açılış ekranı, gizlilik bildirimi, izinler, Android imza ayarı
- [x] Mağaza metinleri taslağı (`store/`), ekran görüntüsü üreten test
- [ ] İmzalama anahtarları ve mağaza kayıtları

### Faz S: Sunucu (sonraya bırakıldı)
Uygulama bu faz olmadan tamdır. Sıra gelince [docs/sunucu-fazi/README.md](docs/sunucu-fazi/README.md) izlenir.
- [x] Şema, erişim kuralları, lig, eşitleme ve abonelik webhook'u yazıldı; gömülü Postgres'te testten geçti
- [x] Uygulama tarafı yazıldı: giriş, eşitleme, lig, Premium ekranları (anahtar verilene kadar gizli)
- [ ] Supabase'e bağlanma kararı ve kurulum
- [ ] İki gerçek cihazla eşitleme, Sandbox'ta satın alma, iade ve iptal denemeleri
- [ ] KVKK aktarım dayanağı ve metinleri, mağaza veri beyanının yenilenmesi

**Çıkış:** Erişim testleri gerçek projede geçer; Security Advisor'da açıklanmamış uyarı yok.

### Faz 6: Beta
- [ ] 1.500 kelime yayında
- [ ] TestFlight ve Play kapalı testi (12 kişi, 14 gün; 20 kişi davet et)
- [ ] Erişilebilirlik, yük ve güvenlik denetimi
- [ ] KVKK metinleri hukukçu onayı

**Çıkış:** Kilitlenmesiz oturum %99,8; açık kritik hata yok; mağaza listesindeki tüm kutular dolu.

### Faz 7: Yayın
- [ ] Mağaza görselleri ve metinleri
- [ ] Android'de kademeli yayın: %5, %20, %50, %100
- [ ] iOS'ta 7 günlük aşamalı yayın
- [ ] Geri alma planı ve özellik anahtarları

**Çıkış:** İki mağazada yayında; ilk haftada kritik hata yok.

### Faz 8: Büyüme
1. YÖKDİL Fen ve Sosyal, YDS
2. e-TEP, TOEFL (2026 biçimi), PTE, IELTS
3. Eşleştirme oyunu, kişisel listeler, arkadaşlar
4. Yapay zekâ ile açıklama: ayrı onay, içerik denetimi ve maliyet sınırıyla

**Zamanlama notu:** 2027 sınav günleri YÖKDİL/1 28 Şubat, YDS/1 28 Mart, YÖKDİL/2 25 Temmuz, YDS/2 21 Kasım (ikincil kaynak; ÖSYM'den doğrulanacak). İlk gerçekçi pazarlama hedefi YÖKDİL/2'dir.

## 16. Riskler

| Risk | Etki | Önlem |
|---|---|---|
| Kelime içeriği yetişmez | Yüksek | 300 kelimeyle beta, haftalık denetim temposu |
| Cam Android'de yavaş | Yüksek | Faz 1 ölçümü, otomatik düz yüzey |
| İsim zayıf marka, itiraz veya benzer ad | Yüksek | Logo ve alan adına para harcamadan TÜRKPATENT kontrolü |
| Rakip kopyalar | Orta | Uzman onaylı içerik, alan uzmanlığı |
| Lig başta boş görünür | Orta | 30 kişi dolana kadar tek grup |
| KVKK aktarım yükümlülüğü | Orta | Hukukçu, Faz S'den önce |
| Geç mağaza reddi | Orta | Bölüm 12 listesi, erken TestFlight incelemesi |

## 17. Senin vereceğin kararlar

1. **Marka:** "Dil Sınavı Hazırlık" iki mağazada aynen çıkmadı; .com ve .app boş. Ad tanımlayıcı olduğu için marka koruması zayıf olabilir. TÜRKPATENT kontrolü yapılmadı.
2. **Uygulama kimliği:** `app.dilsinavihazirlik`. İlk mağaza yüklemesinden sonra değişmez.
3. **İçerik denetimi:** 1.167 kelimeyi kim onaylayacak?
4. **Hesap türü:** Şirket mi, bireysel mi? Bireysel Play hesabı 12 kişilik teste tabidir.
5. **Fen ve sosyal setler:** Şimdi ücretsiz mi eklensin, Premium için mi beklesin? Bugün uygulamada yoklar; bu iki alan ortak akademik kelimelerle çalışır.
