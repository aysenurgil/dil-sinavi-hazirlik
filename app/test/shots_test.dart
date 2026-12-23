@Tags(['shots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilsinavihazirlik/logic/questions.dart';
import 'package:dilsinavihazirlik/main.dart';
import 'package:dilsinavihazirlik/screens/question.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Writes pictures of every screen to SHOTS_DIR. Skipped unless that is set.
final dir = Platform.environment['SHOTS_DIR'];

/// SHOTS_SERVER=1 also draws the parts that wait for the server: league, account and Premium.
final server = Platform.environment['SHOTS_SERVER'] != null;

Future<void> loadFonts() async {
  Future<void> font(String family, String path) async =>
      (FontLoader(family)..addFont(File(path).readAsBytes().then((b) => ByteData.sublistView(b)))).load();
  await font('SF', Platform.environment['SHOTS_FONT'] ?? '/System/Library/Fonts/SFNS.ttf');
  final home = Platform.environment['HOME'], cache = '$home/.pub-cache/hosted/pub.dev';
  final icons = Directory(cache).listSync().whereType<Directory>().firstWhere((d) => d.path.contains('cupertino_icons-'));
  await font('packages/cupertino_icons/CupertinoIcons', '${icons.path}/assets/CupertinoIcons.ttf');
  await font('MaterialIcons', 'build/unit_test_assets/fonts/MaterialIcons-Regular.otf');
}

void main() {
  final key = GlobalKey();
  Future<void> shot(WidgetTester t, String name) async {
    await t.runAsync(() async {
      final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f.first);
    await t.tap(f.first);
    await settle(t);
  }

  Future<void> back(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await settle(t);
  }

  for (final (name, size, platform, dark, pad) in const [
    ('ios', Size(393, 852), TargetPlatform.iOS, false, EdgeInsets.fromLTRB(0, 59, 0, 34)),
    ('ios-dark', Size(393, 852), TargetPlatform.iOS, true, EdgeInsets.fromLTRB(0, 59, 0, 34)),
    ('android', Size(412, 915), TargetPlatform.android, false, EdgeInsets.fromLTRB(0, 40, 0, 24)),
    ('yatay', Size(874, 402), TargetPlatform.iOS, false, EdgeInsets.fromLTRB(62, 0, 62, 21)),
    ('duo', Size(890, 626), TargetPlatform.iOS, false, EdgeInsets.fromLTRB(0, 24, 0, 20)),
    ('fold', Size(984, 1092), TargetPlatform.android, true, EdgeInsets.fromLTRB(0, 32, 0, 24)),
  ]) {
    testWidgets('pictures: $name', skip: dir == null, (t) async {
      debugDefaultTargetPlatformOverride = platform;
      debugDisableShadows = false;
      try {
        await t.runAsync(loadFonts);
        t.view.physicalSize = size * 2;
        t.view.devicePixelRatio = 2;
        t.view.padding = t.view.viewPadding = FakeViewPadding(left: pad.left * 2, top: pad.top * 2, right: pad.right * 2, bottom: pad.bottom * 2);
        t.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
        final f = server ? Fixture(shop: FakeShop(available: true), cloud: FakeCloud(email: 'deneme@example.com')) : Fixture(cloud: FakeCloud(available: false));
        f.store.setGoal(30);
        f.shop.premium = server;
        await t.pumpWidget(RepaintBoundary(key: key, child: App(store: f.store, fontFamily: 'SF')));
        await settle(t);
        await shot(t, '$name-01-basla');
        await tap(t, find.text('Devam Et'));
        await shot(t, '$name-02-hedef');
        await t.pumpWidget(const SizedBox());

        // Two weeks of study.
        for (var d = 0; d < 12; d++) {
          f.time = DateTime(2026, 11, 2 + d, 19);
          if (d != 5) f.study(d == 9 ? 34 : 30, missEvery: 5);
        }
        f.time = DateTime(2026, 11, 14, 19);
        f.store
          ..setExamDate(DateTime(2027, 3, 7))
          ..setProfile('Deniz', 0)
          ..finishOnboarding();
        f.study(18, missEvery: 7);
        f.cloud.table = [
          for (final (i, r) in const [('Hızlı Martı 47', 2840), ('Sakin Vaşak 12', 2615), ('Neşeli Yunus 83', 2380), ('Cesur Kartal 20', 2110), ('Bilge Turna 64', 1985), ('Parlak Tilki 31', 1720), ('Usta Kunduz 78', 1540)].indexed)
            (place: i + 1, nickname: r.$1, xp: r.$2, isMe: i == 3, tier: 2)
        ];
        await t.pumpWidget(RepaintBoundary(key: key, child: App(store: f.store, fontFamily: 'SF')));
        await settle(t);
        await shot(t, '$name-03-bugun');
        if (name == 'ios') {
          // The middle of a move, frame by frame.
          await t.tap(find.bySemanticsLabel('Özet'));
          await t.pump();
          for (var i = 1; i <= 4; i++) {
            await t.pump(const Duration(milliseconds: 75));
            await shot(t, 'gecis-$i');
          }
          await settle(t);
          await tap(t, find.bySemanticsLabel('Bugün'));
        }
        for (final (n, tab) in const [('04-ozet', 'Özet'), ('05-lig', 'Lig'), ('06-profil', 'Profil')]) {
          if (tab == 'Lig' && !server) continue;
          await tap(t, find.bySemanticsLabel(tab));
          await shot(t, '$name-$n');
        }
        await tap(t, find.text('Kelimelerim'));
        await shot(t, '$name-07-kelimeler');
        await tap(t, find.text((f.store.order.map((id) => f.store.book.words[id]!.lemma).toList()..sort()).first));
        await shot(t, '$name-08-kelime');
        await back(t);
        await back(t);
        await tap(t, find.text(server ? 'Hesap' : 'Verilerim'));
        await shot(t, '$name-09-hesap');
        await tap(t, find.text(server ? 'Hesabımı sil' : 'Verilerimi sil'));
        await shot(t, '$name-10-sil');
        await tap(t, find.text('Vazgeç'));
        await back(t);
        if (server) {
          f.shop.grant(false);
          await settle(t);
          await tap(t, find.text('Premium'));
          await shot(t, '$name-11-premium');
          await back(t);
        }
        await tap(t, find.text('Sınavım'));
        await shot(t, '$name-12-sinav');
        await back(t);
        if (server) f.shop.grant(true);
        await settle(t);

        await tap(t, find.text('Deniz'));
        await shot(t, '$name-18-duzenle');
        await tap(t, find.text('Kaydet'));
        await tap(t, find.bySemanticsLabel('Bugün'));
        await tap(t, find.text('Sınav soruları'));
        Question q() => t.widget<OptionList>(find.byType(OptionList)).question;
        for (var i = 0; i < 10; i++) {
          if (i == 0) await shot(t, '$name-19-bosluk');
          await tap(t, find.text(q().options[(q().right + (i == 1 ? 1 : 0)) % 3]).last);
          if (i < 2) await shot(t, '$name-20-yanit-$i');
          await tap(t, find.text('Devam Et'));
        }
        await shot(t, '$name-21-prova');
        await tap(t, find.text('Bitti'));

        await tap(t, find.bySemanticsLabel('Kartlar'));
        await shot(t, '$name-13-kart');
        await tap(t, find.text('Anlamını Göster'));
        await shot(t, '$name-14-arka');
        final card = t.getCenter(find.text(f.store.book.words[f.store.queue().first]!.en));
        final g = await t.startGesture(card);
        await g.moveBy(const Offset(40, 0));
        await g.moveBy(const Offset(70, 6));
        await t.pump(const Duration(milliseconds: 50));
        await shot(t, '$name-15-kaydir');
        await g.moveBy(const Offset(-110, -6));
        await t.pump(const Duration(milliseconds: 500));
        await g.up();
        await settle(t);
        while (find.byType(OptionList).evaluate().isEmpty) {
          if (find.text('Anlamını Göster').evaluate().isNotEmpty) await tap(t, find.text('Anlamını Göster'));
          await tap(t, find.text('Biliyorum'));
        }
        await shot(t, '$name-16-kontrol');
        await tap(t, find.text(q().options[q().right]).last);
        while (find.text('Bitti').evaluate().isEmpty) {
          await tap(t, find.text('Anlamını Göster'));
          await tap(t, find.text('Bilmiyorum'));
        }
        if (name == 'ios' || name == 'ios-dark') await shot(t, '$name-17-kutlama');
        await settle(t);
        await shot(t, '$name-17-bitti');
        await t.pump(const Duration(seconds: 6));
      } finally {
        debugDefaultTargetPlatformOverride = null;
        debugDisableShadows = true;
        t.view.reset();
        t.platformDispatcher.clearAllTestValues();
      }
    });
  }
}
