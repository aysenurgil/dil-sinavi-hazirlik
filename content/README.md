# Kelime içeriği

Her set bir TSV dosyasıdır. İlk satır başlıktır, sütunlar sekmeyle ayrılır.

| Sütun | Kural |
|---|---|
| `lemma` | Sözlük biçimi, küçük harf. Fiilde `to` yazılmaz |
| `pos` | `isim`, `fiil`, `sıfat`, `zarf`, `bağlaç`, `edat` |
| `ipa` | İngiliz İngilizcesi telaffuzu, eğik çizgisiz |
| `tr` | En sık 1-3 Türkçe karşılık, virgülle; en çok 60 karakter |
| `en` | Özgün örnek cümle, 6-14 sözcük, en çok 110 karakter. Kelime veya çekimli hâli geçer |
| `en_tr` | Cümlenin doğal Türkçesi |
| `syn` | 0-3 eş anlamlı, noktalı virgülle |
| `ant` | 0-2 zıt anlamlı, noktalı virgülle |

- ÖSYM, ETS, IELTS, Pearson soruları ve ticari sözlük metinleri kopyalanmaz.
- `free/` uygulamayla gelir. `premium/` yalnız sunucudan iner ve depoya eklenmez.
- `reviewed.txt`: alan uzmanının onayladığı kelimeler. Onaysız kelimeyle mağaza sürümü derlenmez.
- Üret ve denetle: `python3 content/build.py`. Yayın kapısı: `python3 content/build.py --release`.
