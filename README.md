# Dil Sınavı Hazırlık

YDS, YÖKDİL (Sağlık, Fen, Sosyal), e-TEP, TOEFL iBT, PTE Academic ve IELTS adayları için oyunlaştırılmış akademik İngilizce kelime uygulaması. iOS, Android ve katlanır telefonlar.

**Durum:** Uygulama yazıldı, testlerden geçiyor. Bütünüyle telefonda çalışır; sunucu bağlı değil. Kelimeler uzman onayı bekliyor, mağazaya hazır değil. Ayrıntı: [PLAN.md](PLAN.md).

| Klasör | İçerik | Sınama |
|---|---|---|
| `app/` | Flutter uygulaması (3.50.4) | `cd app && flutter test --exclude-tags shots` |
| `content/` | Kelime tabloları | `python3 content/build.py` |
| `web/` | Yasal ve destek sayfaları | `python3 web/build.py` |
| `design/` | Onaylı tasarımın kaynağı | `python3 design/build.py && node design/check.js` |
| `supabase/` | Sonraki faz: sunucu | `cd supabase/tests && npm ci && npm test` |

Çalıştır: `cd app && flutter run`. Yayın adımları: [docs/yayin.md](docs/yayin.md).

Tüm hakları saklıdır. Sınav adları sahiplerine aittir; bu proje ÖSYM, ETS, Pearson, British Council, IDP veya Cambridge ile bağlantılı değildir.
