import 'package:dilsinavihazirlik/data/words.dart';
import 'package:dilsinavihazirlik/logic/questions.dart';
import 'package:dilsinavihazirlik/main.dart';
import 'package:dilsinavihazirlik/screens/profile.dart' show SwitchRow;
import 'package:dilsinavihazirlik/screens/question.dart';
import 'package:dilsinavihazirlik/screens/round.dart';
import 'package:dilsinavihazirlik/ui/motion.dart';
import 'package:dilsinavihazirlik/ui/parts.dart';
import 'package:dilsinavihazirlik/ui/theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Pumps the whole app at a phone size. [still] switches animations off.
Future<void> open(WidgetTester t, Fixture f, {Size size = const Size(390, 844), double text = 1, bool still = true}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: still);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(App(store: f.store));
  await t.pump();
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.tap(f.first);
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('a new user picks an exam and lands on the first card', (t) async {
    final f = Fixture();
    await open(t, f);
    await tap(t, find.text('YÖKDİL Sağlık'));
    await tap(t, find.text('Devam Et'));
    await tap(t, find.text('10'));
    await tap(t, find.text('Kartlara Başla'));
    await t.pump(const Duration(seconds: 1));
    expect((f.store.exam, f.store.goal, f.store.onboarded), (Exam.yokdilSaglik, 10, true));
    expect(find.text('0 / 10'), findsOneWidget);
    expect(find.text(f.store.book.words[f.store.queue().first]!.lemma), findsOneWidget);
  });

  testWidgets('swipes answer, save and go back', (t) async {
    final f = Fixture()..store.finishOnboarding();
    await open(t, f);
    await tap(t, find.text('Başla'));
    final ids = f.store.queue();
    Finder card(int i) => find.text(f.store.book.words[ids[i]]!.lemma);
    await t.drag(card(0), const Offset(200, 0));
    await t.pump();
    expect((f.store.cards[ids[0]]!.lapses, find.text('1 / 30').evaluate().length), (0, 1));
    await t.drag(card(1), const Offset(-200, 0));
    await t.pump();
    expect(f.store.cards[ids[1]]!.lapses, 1);
    await t.drag(card(2), const Offset(0, -300));
    await t.pump();
    expect(f.store.favourites, {ids[2]});
    expect(f.store.cards.length, 2);
    await t.drag(card(3), const Offset(40, 0));
    await t.pump();
    expect(f.store.cards.length, 2, reason: 'a small drag is not an answer');
    await tap(t, find.text('Anlamını Göster'));
    expect(find.text(f.store.book.words[ids[3]]!.en), findsOneWidget);
    await tap(t, find.text('Bilmiyorum'));
    expect(f.store.cards.length, 3);
    await tap(t, find.text('Son kartı geri al'));
    expect(f.store.cards.length, 2);
    await tap(t, find.bySemanticsLabel('Turu kapat'));
    expect(find.text('Bugün'), findsWidgets);
    expect(f.store.rounds, 1);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('a whole round ends with the summary, checks included', (t) async {
    final f = Fixture()
      ..store.finishOnboarding()
      ..store.setGoal(10);
    await open(t, f);
    await tap(t, find.text('Başla'));
    for (var i = 0; i < 10; i++) {
      final w = f.store.book.words[f.store.queue().first]!;
      await tap(t, find.text('Anlamını Göster'));
      await tap(t, find.text('Biliyorum'));
      if (find.text('${w.lemma} ne demek?').evaluate().isNotEmpty) {
        await tap(t, find.text(w.tr).last);
        await t.pump(const Duration(seconds: 1));
      }
    }
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Bugünlük tamam'), findsOneWidget);
    expect(find.text('10'), findsWidgets);
    await tap(t, find.text('Bitti'));
    expect(find.text('Bir Tur Daha'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('buying asks for no account and shows price and renewal', (t) async {
    final f = Fixture(shop: FakeShop(available: true))..store.finishOnboarding();
    await open(t, f);
    await tap(t, find.text('Profil'));
    await tap(t, find.text('Premium'));
    expect(find.text('Abone Ol: ₺699,99 / yıl'), findsOneWidget);
    await t.scrollUntilVisible(find.textContaining('kendiliğinden yenilenir'), 100, scrollable: find.byType(Scrollable).last);
    expect(find.text('Satın almayı geri yükle'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Aylık abonelik'), -50, scrollable: find.byType(Scrollable).last);
    await tap(t, find.text('Aylık abonelik'));
    await tap(t, find.text('Abone Ol: ₺99,99 / ay'));
    expect((f.shop.boughtFor, f.store.unlimited), ('anon', true));
  });

  testWidgets('sign in, then delete the account', (t) async {
    final f = Fixture()..store.finishOnboarding();
    f.study(5);
    await open(t, f);
    await tap(t, find.text('Profil'));
    await tap(t, find.text('Hesap'));
    await tap(t, find.text('Giriş Yap'));
    await tap(t, find.text('Kod Gönder'));
    expect(find.text('E-posta adresini kontrol et.'), findsOneWidget);
    await t.enterText(find.byType(EditableText), 'a@example.com');
    await tap(t, find.text('Kod Gönder'));
    await t.enterText(find.byType(EditableText), '000000');
    await tap(t, find.text('Onayla'));
    expect(find.textContaining('Kod yanlış'), findsOneWidget);
    await t.enterText(find.byType(EditableText), '123456');
    await tap(t, find.text('Onayla'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('a@example.com'), findsOneWidget);
    await tap(t, find.text('Hesabımı sil'));
    await tap(t, find.text('Kalıcı olarak sil'));
    await t.pump(const Duration(seconds: 1));
    expect((f.cloud.deleted, f.store.totalXp), (true, 0));
  });

  testWidgets('without a server the app is complete and offers nothing it cannot do', (t) async {
    final f = Fixture(cloud: FakeCloud(available: false))..store.finishOnboarding();
    f.store.setExam(Exam.yokdilFen);
    await open(t, f);
    expect(find.text('Lig'), findsNothing);
    await tap(t, find.text('Profil'));
    for (final absent in ['Premium', 'Hesap']) {
      expect(find.text(absent), findsNothing);
    }
    await tap(t, find.text('Verilerim'));
    expect(find.text('Giriş Yap'), findsNothing);
    f.study(5);
    await tap(t, find.text('Verilerimi sil'));
    await tap(t, find.text('Kalıcı olarak sil'));
    await t.pump(const Duration(seconds: 1));
    expect((f.store.totalXp, f.store.unlimited), (0, true));
  });

  testWidgets('practice: ten questions, then the mistakes as cards', (t) async {
    final f = Fixture()..store.finishOnboarding();
    f.study(9);
    await open(t, f);
    expect(find.textContaining('9 / 10'), findsOneWidget);
    f.study(3);
    await t.pump();
    await tap(t, find.text('Sınav soruları'));
    for (var i = 0; i < 10; i++) {
      final q = t.widget<OptionList>(find.byType(OptionList)).question;
      expect(find.text(q.prompt), findsOneWidget);
      if (q.ask == Ask.gap) expect(find.text(q.word.enTr), findsOneWidget);
      await tap(t, find.text(q.options[i < 2 ? (q.right + 1) % 3 : q.right]).last);
      expect(find.text(i < 2 ? 'Doğrusu: ${q.options[q.right]}' : 'Doğru'), findsOneWidget);
      await tap(t, find.text('Devam Et'));
    }
    expect((find.text('8 / 10').evaluate().length, find.text('Prova bitti').evaluate().length), (1, 1));
    await tap(t, find.text('Yanlışları Çalış'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('0 / 2'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('a new user can take the level test first', (t) async {
    final f = Fixture();
    await open(t, f);
    await tap(t, find.text('Devam Et'));
    await tap(t, find.text('Seviyemi ölç'));
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < 20; i++) {
      final q = t.widget<OptionList>(find.byType(OptionList)).question;
      await tap(t, i < 4 ? find.text(q.options[q.right]) : find.text('Bilmiyorum'));
    }
    expect(find.text('Test bitti'), findsOneWidget);
    expect(find.textContaining('${f.store.later.length} kelimeyi sona aldık'), findsOneWidget);
    expect((f.store.later.length > 100, f.store.cards.length), (true, 0));
    await tap(t, find.text('Kartlara Başla'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Anlamını Göster'), findsOneWidget);
  });

  testWidgets('name and picture are saved', (t) async {
    final f = Fixture()..store.finishOnboarding();
    await open(t, f);
    await tap(t, find.text('Profil'));
    await tap(t, find.text('Adını ekle'));
    await t.enterText(find.byType(EditableText), 'Deniz');
    await tap(t, find.bySemanticsLabel('Roket'));
    await tap(t, find.text('Kaydet'));
    expect((f.store.name, f.store.avatar, find.text('Deniz').evaluate().length), ('Deniz', 6, 1));
  });

  testWidgets('back up here, restore on a new phone; a wrong file changes nothing', (t) async {
    final a = Fixture(cloud: FakeCloud(available: false))..store.finishOnboarding();
    a.study(12);
    await open(t, a);
    await tap(t, find.text('Profil'));
    await tap(t, find.text('Verilerim'));
    await tap(t, find.text('Yedek al'));
    final b = Fixture(cloud: FakeCloud(available: false));
    b.files.chosen = 'not a backup';
    await t.pumpWidget(const SizedBox());
    await open(t, b);
    await tap(t, find.text('Yedekten geri yükle'));
    expect(find.textContaining('geçerli bir Dil Sınavı Hazırlık yedeği değil'), findsOneWidget);
    await tap(t, find.text('Tamam'));
    b.files.chosen = a.files.shared;
    await tap(t, find.text('Yedekten geri yükle'));
    expect(find.textContaining('12 kelime'), findsOneWidget);
    await tap(t, find.text('Vazgeç'));
    expect((b.store.cards.length, b.store.onboarded), (0, false));
    await tap(t, find.text('Yedekten geri yükle'));
    await tap(t, find.text('Yedeği Yükle'));
    await t.pump(const Duration(seconds: 1));
    expect((b.store.cards.length, b.store.totalXp, find.text('Bugün').evaluate().isNotEmpty), (12, a.store.totalXp, true));
  });

  testWidgets('moving between tabs: one screen left at the end, also after quick taps', (t) async {
    final f = Fixture(cloud: FakeCloud(available: false))..store.finishOnboarding();
    f.study(12);
    await open(t, f, still: false);
    await t.pump(const Duration(seconds: 2));
    Finder title(String s) => find.descendant(of: find.byType(Panes), matching: find.text(s));
    Finder tab(String s) => find.byWidgetPredicate((w) => w is Tap && w.label == s);
    await t.tap(tab('Özet'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 120));
    expect(find.byType(Panes), findsNWidgets(2), reason: 'both screens take part in the move');
    await t.tapAt(const Offset(195, 480)); // Where the old screen had its button.
    await t.pump(const Duration(milliseconds: 60));
    expect(find.byType(RoundScreen), findsNothing, reason: 'the leaving screen takes no taps');
    for (final s in ['Profil', 'Bugün', 'Özet', 'Profil', 'Bugün']) {
      await t.tap(tab(s));
      await t.pump(const Duration(milliseconds: 70));
    }
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Panes), findsOneWidget);
    expect(title('Bugün'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a finished day is celebrated once; less motion switches it all off', (t) async {
    for (final still in [false, true]) {
      final f = Fixture(cloud: FakeCloud(available: false))
        ..store.finishOnboarding()
        ..store.setGoal(10);
      f.study(8);
      await t.pumpWidget(const SizedBox());
      await open(t, f, still: still);
      await t.pump(const Duration(seconds: 2));
      await tap(t, find.text('Devam Et'));
      await t.pump(const Duration(seconds: 1));
      for (var i = 0; i < 2; i++) {
        await tap(t, find.text('Anlamını Göster'));
        await tap(t, find.text('Bilmiyorum'));
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.byType(Celebration), findsOneWidget);
      expect(find.text('Bugünlük tamam'), findsOneWidget);
      if (still) {
        await t.pump(const Duration(milliseconds: 50));
        expect(t.binding.transientCallbackCount, 0, reason: 'nothing moves');
      }
      await t.pump(const Duration(seconds: 6));
      await t.pump(const Duration(seconds: 1));
      expect(t.binding.transientCallbackCount, 0, reason: 'nothing keeps running');
      expect(t.takeException(), isNull);
    }
  });

  // Every main screen on a small phone, a phone and an open foldable, normal and very large text.
  for (final size in const [Size(320, 568), Size(390, 844), Size(852, 393), Size(700, 900), Size(890, 626), Size(984, 1092)]) {
    for (final text in const [1.0, 2.0]) {
      for (final platform in const [TargetPlatform.iOS, TargetPlatform.android]) {
        testWidgets('fits $size, text x$text, ${platform.name}', (t) async {
          debugDefaultTargetPlatformOverride = platform;
          try {
            final f = Fixture(cloud: FakeCloud(email: 'a@example.com'))..store.finishOnboarding();
            f.cloud.table = [for (var i = 1; i <= 30; i++) (place: i, nickname: 'Hızlı Martı $i', xp: 3000 - i * 40, isMe: i == 5, tier: 2)];
            f.study(20, missEvery: 4);
            await open(t, f, size: size, text: text);
            for (final tab in ['Özet', 'Lig', 'Profil', 'Kartlar']) {
              await tap(t, find.bySemanticsLabel(tab));
              expect(t.takeException(), isNull, reason: tab);
            }
            await tap(t, find.text('Anlamını Göster'));
            expect(t.takeException(), isNull, reason: 'back of the card');
            await tap(t, find.bySemanticsLabel('Turu kapat'));
            await tap(t, find.bySemanticsLabel('Bugün'));
            await tap(t, find.text('Sınav soruları'));
            for (var i = 0; i < 10; i++) {
              final q = t.widget<OptionList>(find.byType(OptionList)).question;
              await tap(t, find.text(q.options[(q.right + i) % 3]).last);
              expect(t.takeException(), isNull, reason: 'question ${q.prompt}');
              await tap(t, find.text('Devam Et'));
            }
            expect(t.takeException(), isNull, reason: 'practice result');
            await tap(t, find.text('Bitti'));
            await tap(t, find.bySemanticsLabel('Profil'));
            await tap(t, find.text('Adını ekle'));
            expect(t.takeException(), isNull, reason: 'edit profile');
            await t.pump(const Duration(seconds: 6));
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });
      }
    }
  }

  testWidgets('tap targets are big enough and labelled', (t) async {
    final handle = t.ensureSemantics(), f = Fixture()..store.finishOnboarding();
    await open(t, f);
    for (final tab in ['Bugün', 'Özet', 'Lig', 'Profil']) {
      await tap(t, find.bySemanticsLabel(tab));
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    }
    handle.dispose();
  });

  test('text colours are readable on the ice', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
    }

    for (final ice in [Ice.light, Ice.night]) {
      for (final facet in ice.facets) {
        final surface = Color.alphaBlend(ice.mat, facet);
        for (final (name, c, min) in [('ink', ice.ink, 7.0), ('ink2', ice.ink2, 4.5), ('tint', ice.tint, 3.9), ('no', ice.no, 4.0)]) {
          expect(contrast(c, surface), greaterThanOrEqualTo(min), reason: '$name on $surface, dark ${ice.dark}');
          if (name != 'tint') expect(contrast(c, facet), greaterThanOrEqualTo(name == 'no' ? 3.0 : min - .7), reason: '$name on bare ice $facet, dark ${ice.dark}');
        }
      }
    }
  });

  testWidgets('a screen reader can answer without swiping', (t) async {
    final handle = t.ensureSemantics(), f = Fixture()..store.finishOnboarding();
    await open(t, f);
    await tap(t, find.text('Başla'));
    expect(find.byType(RoundGlass), findsOneWidget);
    await tap(t, find.text('Anlamını Göster'));
    await tap(t, find.bySemanticsLabel(RegExp('^Biliyorum')));
    expect(f.store.cards, hasLength(1));
    handle.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('only the tab bar blurs live; the simple look has no blur and no movement', (t) async {
    final f = Fixture(cloud: FakeCloud(available: false))..store.finishOnboarding();
    f.study(12);
    await open(t, f, still: false);
    await t.pump(const Duration(seconds: 3));
    expect(find.byType(BackdropFilter), findsOneWidget);
    await tap(t, find.byWidgetPredicate((w) => w is Tap && w.label == 'Profil'));
    await t.pump(const Duration(seconds: 2));
    await tap(t, find.text('Ayarlar'));
    await t.pump(const Duration(seconds: 1));
    await tap(t, find.descendant(of: find.widgetWithText(SwitchRow, 'Sade görünüm'), matching: find.byType(CupertinoSwitch)));
    expect(f.store.simple, isTrue);
    await t.pump(const Duration(seconds: 2));
    expect(find.byType(BackdropFilter), findsNothing);
    await tap(t, find.byWidgetPredicate((w) => w is RoundGlass && w.label == 'Geri'));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(BackdropFilter), findsNothing);
    await t.tap(find.byWidgetPredicate((w) => w is Tap && w.label == 'Özet'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    expect(find.byType(Panes), findsOneWidget, reason: 'the old screen is gone at once');
    expect(t.takeException(), isNull);
  });
}
