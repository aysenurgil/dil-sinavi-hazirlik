import 'dart:math';

import 'package:dilsinavihazirlik/main.dart';
import 'package:dilsinavihazirlik/screens/question.dart';
import 'package:dilsinavihazirlik/ui/parts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'flow.dart';

/// Screen size and the edges taken by notch, island, camera hole and system bars, in points: left, top, right, bottom.
typedef Phone = (String, TargetPlatform, double, double, EdgeInsets);

const _ios = TargetPlatform.iOS, _android = TargetPlatform.android;
const phones = <Phone>[
  ('iPhone SE 1', _ios, 320, 568, EdgeInsets.only(top: 20)),
  ('iPhone SE 2, SE 3, 8', _ios, 375, 667, EdgeInsets.only(top: 20)),
  ('iPhone 8 Plus', _ios, 414, 736, EdgeInsets.only(top: 20)),
  ('iPhone X, 11 Pro, 12 mini, 13 mini', _ios, 375, 812, EdgeInsets.only(top: 50, bottom: 34)),
  ('iPhone XR, 11', _ios, 414, 896, EdgeInsets.only(top: 48, bottom: 34)),
  ('iPhone 12, 13, 14, 16e', _ios, 390, 844, EdgeInsets.only(top: 47, bottom: 34)),
  ('iPhone 14 Plus, 13 Pro Max', _ios, 428, 926, EdgeInsets.only(top: 47, bottom: 34)),
  ('iPhone 14 Pro, 15, 16', _ios, 393, 852, EdgeInsets.only(top: 59, bottom: 34)),
  ('iPhone 15 Plus, 15 Pro Max', _ios, 430, 932, EdgeInsets.only(top: 59, bottom: 34)),
  ('iPhone 16 Pro, 17', _ios, 402, 874, EdgeInsets.only(top: 62, bottom: 34)),
  ('iPhone Air', _ios, 420, 912, EdgeInsets.only(top: 68, bottom: 34)),
  ('iPhone 16 Pro Max, 17 Pro Max', _ios, 440, 956, EdgeInsets.only(top: 62, bottom: 34)),
  ('small Android, three buttons', _android, 320, 640, EdgeInsets.only(top: 24, bottom: 48)),
  ('cheap Android', _android, 360, 640, EdgeInsets.only(top: 24, bottom: 48)),
  ('Galaxy A, Redmi', _android, 360, 800, EdgeInsets.only(top: 32, bottom: 48)),
  ('Galaxy S', _android, 384, 832, EdgeInsets.only(top: 36, bottom: 24)),
  ('Pixel', _android, 412, 915, EdgeInsets.only(top: 48, bottom: 24)),
  ('Galaxy Z Flip', _android, 360, 880, EdgeInsets.only(top: 38, bottom: 24)),
  ('Galaxy Z Fold, closed', _android, 344, 882, EdgeInsets.only(top: 34, bottom: 24)),
  ('Galaxy Z Fold, open', _android, 768, 860, EdgeInsets.only(top: 36, bottom: 24)),
  ('split screen', _android, 360, 400, EdgeInsets.only(top: 32)),
  ('Android tablet', _android, 800, 1280, EdgeInsets.only(top: 24, bottom: 24)),
  // Held sideways the notch eats the sides.
  ('iPhone SE, sideways', _ios, 667, 375, EdgeInsets.zero),
  ('iPhone 13 mini, sideways', _ios, 812, 375, EdgeInsets.only(left: 50, right: 50, bottom: 21)),
  ('iPhone 16 Pro, sideways', _ios, 874, 402, EdgeInsets.only(left: 62, right: 62, bottom: 21)),
  ('iPhone 17 Pro Max, sideways', _ios, 956, 440, EdgeInsets.only(left: 62, right: 62, bottom: 21)),
  ('cheap Android, sideways', _android, 640, 360, EdgeInsets.only(top: 24, right: 48)),
  ('Pixel, sideways', _android, 915, 412, EdgeInsets.only(left: 48, top: 24, bottom: 24)),
  ('Android tablet, sideways', _android, 1280, 800, EdgeInsets.only(top: 24, bottom: 24)),
];

void main() {
  for (final (name, platform, w, h, edge) in phones) {
    testWidgets(name, (t) async {
      debugDefaultTargetPlatformOverride = platform;
      try {
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(w, h)
          ..padding = FakeViewPadding(left: edge.left, top: edge.top, right: edge.right, bottom: edge.bottom)
          ..viewPadding = FakeViewPadding(left: edge.left, top: edge.top, right: edge.right, bottom: edge.bottom);
        t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);

        /// Nothing overflows, and nothing to tap lies under the notch, the rounded side or off the screen.
        void check(String where) {
          expect(t.takeException(), isNull, reason: where);
          for (final e in find.byType(Tap).hitTestable().evaluate()) {
            final r = t.getRect(find.byElementPredicate((x) => x == e)), what = '$where: ${(e.widget as Tap).label ?? r}';
            if (find.ancestor(of: find.byElementPredicate((x) => x == e), matching: find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal)).evaluate().isNotEmpty) continue;
            expect(r.left, greaterThanOrEqualTo(edge.left), reason: what);
            expect(r.right, lessThanOrEqualTo(w - edge.right), reason: what);
          }
        }

        Future<void> tap(Finder f) async {
          await t.ensureVisible(f.first);
          await t.tap(f.first);
          await t.pump();
          await t.pump(const Duration(milliseconds: 500));
        }

        final f = Fixture(cloud: FakeCloud(available: false));
        await t.pumpWidget(App(store: f.store));
        await t.pump();
        check('welcome');
        await tap(find.text('YDS'));
        await tap(find.text('Devam Et'));
        check('goal');
        await tap(find.text('Kartlara Başla'));
        await t.pump(const Duration(seconds: 1));
        check('card');
        // The buttons that every round needs are inside the screen without scrolling.
        expect(t.getRect(find.text('Anlamını Göster')).bottom, lessThanOrEqualTo(h - edge.bottom));
        await tap(find.text('Anlamını Göster'));
        check('meaning');
        expect(t.getRect(find.text('Bilmiyorum').first).bottom, lessThanOrEqualTo(h - edge.bottom));
        await tap(find.bySemanticsLabel('Turu kapat'));
        f.study(20, missEvery: 4);
        await t.pump();
        for (final tab in ['Özet', 'Profil', 'Bugün']) {
          await tap(find.byWidgetPredicate((w) => w is Tap && w.label == tab));
          check(tab);
        }
        if (w >= 840 && h >= 400) expect(t.getRect(find.text('Devam Et')).bottom, lessThanOrEqualTo(h - edge.bottom), reason: 'the main button needs no scrolling');
        await tap(find.text('Sınav soruları'));
        check('question');
        final q = t.widget<OptionList>(find.byType(OptionList)).question;
        await tap(find.text(q.options[q.right]).last);
        check('answer');
        expect(t.getRect(find.text('Devam Et')).bottom, lessThanOrEqualTo(h - edge.bottom));
        await tap(find.bySemanticsLabel('Soruları kapat'));
        await tap(find.byWidgetPredicate((w) => w is Tap && w.label == 'Özet'));
        await tap(find.textContaining('Pekişiyor'));
        check('words');
        await t.pump(const Duration(seconds: 6));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  for (final (name, w, h) in [('small', 360.0, 640.0), ('large', 440.0, 956.0)]) {
    testWidgets('a new user uses the whole app with all movement on, $name', (t) async {
      addTearDown(t.view.reset);
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(w, h)
        ..padding = const FakeViewPadding(top: 24, bottom: 48);
      await t.pumpWidget(App(store: Fixture(cloud: FakeCloud(available: false)).store));
      await useTheApp(t);
      await t.pump(const Duration(seconds: 6));
    });
  }

  testWidgets('turning the phone and unfolding it keeps the round', (t) async {
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(344, 882);
    final f = Fixture(cloud: FakeCloud(available: false))..store.finishOnboarding();
    await t.pumpWidget(App(store: f.store));
    await t.pump();
    await t.tap(find.text('Başla'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Anlamını Göster'));
    await t.pump(const Duration(milliseconds: 500));
    final word = f.store.book.words[f.store.queue().first]!;
    final r = Random(3);
    for (final size in [const Size(984, 1092), const Size(882, 344), const Size(344, 882), for (var i = 0; i < 12; i++) Size(320 + r.nextInt(1000).toDouble(), 340 + r.nextInt(900).toDouble())]) {
      t.view.physicalSize = size;
      await t.pump();
      expect(t.takeException(), isNull, reason: '$size');
      expect(find.text(word.lemma), findsWidgets, reason: '$size');
      expect(find.text('Bilmiyorum'), findsWidgets, reason: 'still turned over at $size');
    }
  });
}
