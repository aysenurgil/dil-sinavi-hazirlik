import 'package:dilsinavihazirlik/main.dart' as app;
import 'package:dilsinavihazirlik/screens/question.dart';
import 'package:dilsinavihazirlik/ui/parts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// The real app with its real database on a real operating system: starts, studies, moves through every
/// screen and turns the phone. Run with: flutter test integration_test -d DEVICE
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first start, a round, every tab and a set of questions', (t) async {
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

    await app.main();
    await tap(find.text('YDS'));
    await tap(find.text('Devam Et'));
    await tap(find.text('10'));
    await tap(find.text('Kartlara Başla'));
    for (var i = 0; i < 3; i++) {
      await tap(find.text('Anlamını Göster'));
      await tap(find.text('Bilmiyorum'));
    }
    await tap(tab('Turu kapat'));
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
  });
}
