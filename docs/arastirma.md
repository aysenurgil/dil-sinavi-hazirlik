# Dil Sınavı Hazırlık: araştırma

Tarih: 23 Aralık 2026

## Karar özeti

1. Kaydırma, FSRS, lig ve seri artık fark yaratmıyor; rakiplerde var. Fark, **YÖKDİL alanlarına göre ayrılmış, uzman denetimli içerik** ve **doğrulanan bilgi** olmalı.
2. İlk sürüm YÖKDİL Sağlık ile başlamalı. Diğer sınavlar aynı altyapıya içerik paketi olarak eklenir.
3. "Biliyorum" kaydırması tek başına güvenilir ölçü değil. Tasarımda her dördüncü "Biliyorum" kısa bir soruyla sınanıyor. Bu oran bir tasarım varsayımı, kullanıcı testiyle ayarlanmalı.

## Rakipler (App Store Türkiye)

| Uygulama | İçerik | Öne çıkan | Fiyat | Puan |
|---|---|---|---|---|
| [Lexi](https://apps.apple.com/tr/app/lexi-yds-vocabulary-builder/id6740161440) | 4.188 kart, 4.224 soru | Kaydırma, eşleştirme, 14 deneme | Ücretsiz | 5,0 (6 oy) |
| [Vocadu](https://apps.apple.com/tr/app/vocadu-yds-exam-vocabulary/id6807431006) | Belirtilmemiş | FSRS, düello, haftalık lig, seri | 129,99 TL/ay, 619,99 TL/yıl, 1.499 TL ömür boyu | Yeterli oy yok |
| [YDS-YÖKDİL Kelime Ezberleme](https://apps.apple.com/tr/app/yds-y%C3%B6kdi-l-kelime-ezberleme/id6756512949?l=tr) | 5.000+ kelime, 15 kategori | Unutma eğrisi, sıralama, İngiliz ve Amerikan sesi | 125 TL/ay, 450 TL/yıl | 4,6 (38 oy) |
| [Kelime+](https://apps.apple.com/tr/app/kelime-yds-y%C3%B6kdi-l-haz%C4%B1rl%C4%B1k/id1547166351?l=tr) | 1.000 + 1.000 kelime | Sık çıkan kelimeler | 49,99 TL/ay, 149,99 TL/yıl | 4,6 (yaklaşık 1.700 oy) |
| [Dilci](https://apps.apple.com/tr/app/dilci-yds-y%C3%B6kdi-l-ydt-haz%C4%B1rl%C4%B1k/id6756305419?l=tr) | 405 kelime, 8.000 soru | 120 deneme, yapay zekâ açıklaması | 189 TL/ay, 1.889,99 TL/yıl | 4,2 (18 oy) |

Dilolog ve TestBook'un Google Play sayfaları okunamadı.

**Fiyat:** Önerilen 799-999 TL/yıl, doğrudan kelime rakiplerinin (149,99-619,99 TL) üstünde. Başlangıç testi için 99-129 TL/ay ve 449-599 TL/yıl daha savunulabilir.

## Sınavlar

- YDS ve YÖKDİL: 80 soru, 180 dakika. YÖKDİL üç ayrı alan kitapçığından oluşuyor ([Rehber Panda](https://rehberpanda.com/yokdil-nedir/)). Kelime sorusu sayısı için kaynaklar çelişiyor.
- 2027 tarihleri: YÖKDİL/1 28 Şubat, YDS/1 28 Mart, YÖKDİL/2 25 Temmuz, YDS/2 21 Kasım; e-TEP 30 Ocak, 3 Nisan, 17 Temmuz, 13 Kasım ([Temadil](https://temadil.com/blog/389/2027-yds,-yokdil-ve-e-tep-takvimi)). İkincil kaynak; uygulamaya girmeden ÖSYM'den doğrulanmalı.
- TOEFL iBT 21 Ocak 2026'da değişti: uyarlamalı Reading ve Listening, 1-6 puan ölçeği ([Study.com](https://study.com/resources/all-toefl-test-changes.html)). Eski formata göre içerik üretilmemeli.
- IELTS'in ÖSYM eşdeğerlik tablosunda olmadığı birçok kaynakta yazıyor ([Tutoryum](https://tutoryum.com/rehber/yds-yokdil-ielts-toefl-hangi-sinav)), ama resmî tabloda doğrulanmadı ([ÖSYM](https://osym.gov.tr/uluslararasi-yabanci-dil-sinavlari-esdegerlikleri)). Bu yüzden tasarımda "Yurt dışı başvuru" diye geçiyor.

## Öğrenme yöntemi

- 25 çalışmalık bir derleme, aralıklı tekrarın kelime kalıcılığını desteklediğini bildiriyor ([Shalehah ve ark., 2026](https://consensus.app/papers/details/w:d41b8c5a-4fa8-497e-9233-a7fba0038b48/?utm_source=claude_desktop)).
- Anki kullanan 62 öğrencide çalışma günü ile başarı ilişkili, ama öğrenciler uygulamayı sevmemiş ([Seibert Hanson ve ark., 2019](https://consensus.app/papers/details/w:a8006200-2839-4ca3-be1d-cf42d2471527/?utm_source=claude_desktop)). Eğlenceli arayüzün gerekçesi bu.
- Hatırlamaya çalışmak, yeniden okumaktan daha etkili ([Huang ve ark., 2025](https://consensus.app/papers/details/w:1257dd13-9952-4673-b183-751005471bd3/?utm_source=claude_desktop)).
- 166 kişilik deneyde puan ve ilerleme çubuğu motivasyonu artırmış, öğrenmeyi artırmamış ([Utrecht Üniversitesi, 2025](https://research-portal.uu.nl/en/publications/gamified-feedback-in-adaptive-retrieval-practice-points-and-progr/)). Oyunlaştırma geri dönüş için, öğrenme için tekrar motoru gerekli.
- Tekrar motoru: FSRS. Karşılaştırmada kullanıcıların %99,6'sında tahmin hatası SM-2'den düşük ([Expertium](https://expertium.github.io/Benchmark.html)); aynı sayfa tam adil karşılaştırmanın mümkün olmadığını da söylüyor. Hazır Dart paketi var, MIT lisanslı ([pub.dev/fsrs](https://pub.dev/packages/fsrs)).

## Kelime verisi ve lisans

- NAWL (957 kelime) CC BY-SA 4.0: ticari kullanım serbest, kaynak göstermek ve türetilen listeyi aynı lisansla paylaşmak gerekiyor ([NAWL](https://www.newgeneralservicelist.com/new-academic-word-list)).
- NGSL (2.809 kelime) ticari kullanıma açık ([NGSL](https://www.newgeneralservicelist.com/)).
- AWL'nin kullanım koşulları doğrulanamadı; izin netleşmeden kullanılmamalı.
- Wiktionary de CC BY-SA ([koşullar](https://en.wiktionary.org/wiki/Wiktionary:Copyrights)).
- ÖSYM soruları kopyalanmamalı. Örnek cümleler özgün yazılmalı, alan uzmanı denetlemeli.
- 10.000 kelime ilk sürüm için fazla. Öneri: 1.500 denetlenmiş kelime (800 ortak akademik, 700 sağlık).

## İsim

App Store (TR, ABD), Google Play araması ve .com/.app kayıtları 23 Aralık 2026'da kontrol edildi.

| İsim | Mağazalar | .com / .app |
|---|---|---|
| **Dil Sınavı Hazırlık** (seçildi) | Aynı adlı uygulama çıkmadı | Boş / boş |
| Buzul (elendi) | Aynı adlı uygulama çıkmadı | Dolu / boş |
| Kelix (elendi, beğenilmedi) | Çıkmadı | Dolu / dolu |
| Ezbera | Çıkmadı | Dolu / boş |
| Kırağı | "Kırağı Geçidi" adlı oyun var | Dolu / boş |
| Kelimu | Çıkmadı | Dolu / boş |
| Kelimento | Çıkmadı | Boş / boş |
| Sözpare, Dağarca, Lügatçe | Çıkmadı | Boş / boş |
| Bildim, Kelimo, Vokab, Kelma, Bilio, Wordly, Lexora, Vocabia, Aklımda | Var | Çoğu dolu |

Kelimu, dolu olan Kelimo'ya çok benzediği için önerilmedi. "Belledim" boştu ama argo çağrışımı nedeniyle elendi. TÜRKPATENT marka araştırması yapılmadı.

## Katlanır telefonlar

- iPhone Duo: iç 7,6 inç 1878 x 2670, dış 5,4 inç 1398 x 2034 piksel ([Apple](https://www.apple.com/iphone-duo/specs/)).
- Galaxy Z Fold8: iç 7,6 inç 1848 x 2448, dış 5,5 inç 1248 x 1972 piksel ([Samsung](https://news.samsung.com/za/the-galaxy-z-fold8-match-the-ratio-max-the-joy)).
- Uyarlanmayan uygulama iPhone Duo açıkken tam ekran olmuyor ([Adapty](https://adapty.io/blog/adapt-your-ios-app-to-iphone-duo/)).

## Teknik yön

Mimari, performans, güvenlik, mağaza şartları ve fazlar: [PLAN.md](../PLAN.md).
