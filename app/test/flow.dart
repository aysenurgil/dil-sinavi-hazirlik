import 'package:dilsinavihazirlik/screens/question.dart';
import 'package:dilsinavihazirlik/ui/parts.dart';
import 'package:flutter_test/flutter_test.dart';

/// First start, a round, every tab and a set of questions: once in the ordinary tests with made-up services,
/// once on a real operating system (integration_test/app_test.dart).
Future<void> useTheApp(WidgetTester t) async {
  Future<void> until(Finder f) async {
    for (var i = 0; i < 150 && f.evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(f, findsWidgets);
    await t.pump(const Duration(milliseconds: 700)); // Transitions end.
  }

  Future<void> tap(Finder f) async {
    await until(f);
    await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(f.first);
    await t.pump(const Duration(milliseconds: 700));
  }

  Finder tab(String s) => find.byWidgetPredicate((w) => w is Tap && w.label == s);

  await tap(find.text('YDS'));
  await tap(find.text('Devam Et'));
  await tap(find.text('10'));
  await tap(find.text('Kartlara Başla'));
  // The whole goal of the day: exam questions open after ten words.
  for (var i = 0; i < 10; i++) {
    await tap(find.text('Anlamını Göster'));
    await tap(find.text('Bilmiyorum'));
  }
  await until(find.text('Bugünlük tamam'));
  await tap(find.text('Bitti'));
  for (final s in ['Özet', 'Profil', 'Bugün']) {
    await tap(tab(s));
    expect(t.takeException(), isNull, reason: s);
  }
  await tap(find.text('Sınav soruları'));
  for (var i = 0; i < 10; i++) {
    await until(find.byType(OptionList));
    final q = t.widget<OptionList>(find.byType(OptionList).last).question;
    await tap(find.text(q.options[q.right]).last);
    await tap(find.text('Devam Et').last);
  }
  await tap(find.text('Bitti'));
  await until(tab('Bugün'));
  expect(t.takeException(), isNull);
}
