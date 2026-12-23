# Sunucu fazı

**Bekliyor.** 23 Aralık 2026 kararı: Supabase şimdilik bağlanmıyor.

Bu klasördeki yasal metinler ve gizlilik bildirimi, hesap ve Premium açıldığında `app/assets/legal/` ile `app/ios/Runner/PrivacyInfo.xcprivacy` yerine geçecek taslaklardır.

## Supabase'deki durum

`dil-sinavi-hazirlik` projesi (Frankfurt, ücretsiz plan) karar öncesinde açıldı ve yalnız `0001_init.sql` uygulandı. İçinde veri yok, uygulama ona bağlı değil. Kullanılmayacaksa Supabase panelinden durdurulabilir veya silinebilir.

## Sıra gelince

1. `0002_sync_league_account.sql` dosyasını SQL Editor'de çalıştır. İçindeki `drop` komutları yalnız 0001'deki boş yapıları değiştirir.
2. `supabase/seed.sql` ve depoda olmayan `content/premium/seed.sql` dosyalarını yükle. Onaysız kelimeler taslak kalır ve görünmez.
3. Authentication: anonim girişi aç, e-posta şablonuna `{{ .Token }}` koy, kendi SMTP hizmetini bağla, CAPTCHA ve hız sınırlarını aç.
4. `revenuecat-webhook` işlevini JWT denetimi kapalı olarak kur. En az 32 karakterlik `REVENUECAT_WEBHOOK_SECRET` üret; RevenueCat'te Authorization değerini `Bearer <gizli değer>` yap.
5. RevenueCat'te `premium` hakkını, aylık ve yıllık ürünleri tanımla.
6. Security ve Performance Advisor uyarılarını incele. `SECURITY DEFINER` uyarısı `league_table`, `submit_reviews`, `my_days`, `roll_nickname`, `delete_account` için bilinçlidir: her biri yalnız çağıran kişinin satırlarıyla çalışır.
7. Uygulamayı anahtarlarla derle: `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=sb_publishable_... --dart-define=RC_IOS_KEY=... --dart-define=RC_ANDROID_KEY=...`. Lig, Hesap ve Premium kendiliğinden görünür.
8. Yasal metinleri, gizlilik bildirimini ve mağaza veri beyanlarını değiştir.
