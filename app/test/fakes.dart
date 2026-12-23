import 'dart:io';
import 'dart:ui' show Rect;

import 'package:dilsinavihazirlik/data/db.dart';
import 'package:dilsinavihazirlik/data/words.dart';
import 'package:dilsinavihazirlik/logic/store.dart';
import 'package:dilsinavihazirlik/services/services.dart';

class FakeSpeech implements Speech {
  final said = <String>[];
  @override
  Future<void> say(String english) async => said.add(english);
}

class FakeFiles implements Files {
  String? shared, chosen;
  @override
  Future<void> share(String name, String text, Rect? from) async => shared = text;
  @override
  Future<String?> open() async => chosen;
}

class FakeReminders implements Reminders {
  bool allow = true;
  List<DateTime> planned = const [];
  @override
  Future<bool> askPermission() async => allow;
  @override
  Future<void> schedule(List<DateTime> times) async => planned = times;
}

class FakeShop extends Shop {
  FakeShop({this.available = false, this.premium = false});
  @override
  bool available, premium;
  String? boughtFor;

  void grant(bool on) {
    premium = on;
    notifyListeners();
  }

  @override
  Future<List<Offer>> offers() async => const [(id: 'y', title: 'Yıllık', price: '₺699,99', period: 'yıl'), (id: 'm', title: 'Aylık', price: '₺99,99', period: 'ay')];
  @override
  Future<bool> buy(String offerId, String? userId) async {
    boughtFor = userId;
    grant(true);
    return true;
  }

  @override
  Future<bool> restore(String? userId) async => premium;
}

class FakeCloud extends Cloud {
  FakeCloud({this.email, this.available = true});
  @override
  String? email;
  bool online = true, deleted = false;
  int syncs = 0;
  List<LeagueRow> table = const [];

  @override
  final bool available;
  @override
  bool get signedIn => email != null;
  @override
  String? get userId => email == null ? null : 'u1';
  void _check() {
    if (!online) throw const AppError('İnternete bağlanılamadı.');
  }

  @override
  Future<void> sendCode(String email) async => _check();
  @override
  Future<void> verify(String email, String code) async {
    if (code != '123456') throw const AppError('Kod yanlış veya süresi dolmuş.');
    this.email = email;
    notifyListeners();
  }

  @override
  Future<String?> ensureUserId() async {
    _check();
    return userId ?? 'anon';
  }

  @override
  Future<void> signOut() async => email = null;
  @override
  Future<void> deleteAccount() async {
    _check();
    deleted = true;
    email = null;
  }

  @override
  Future<void> sync(Db db, Profile profile, {required DateTime now}) async {
    _check();
    syncs++;
  }

  @override
  Future<List<LeagueRow>> league() async {
    _check();
    return table;
  }

  @override
  Future<String?> nickname({bool roll = false}) async => roll ? 'Sakin Vaşak 12' : 'Hızlı Martı 47';
  @override
  Future<List<Word>> downloadDeck(String deck) async => const [];
  @override
  Future<void> reportWord(int wordId, String reason) async => _check();
}

final realBook = File('assets/words.json').readAsStringSync();

class Fixture {
  Fixture({FakeShop? shop, FakeCloud? cloud, DateTime? at, Db? db})
      : shop = shop ?? FakeShop(),
        cloud = cloud ?? FakeCloud(),
        time = at ?? DateTime(2026, 11, 14, 19),
        db = db ?? Db.memory() {
    store = make();
  }
  final FakeShop shop;
  final FakeCloud cloud;
  final Db db;
  final speech = FakeSpeech();
  final files = FakeFiles();
  final reminders = FakeReminders();
  DateTime time;
  late Store store;

  Store make() => Store(db: db, book: WordBook.parse(realBook), cloud: cloud, shop: shop, reminders: reminders, speech: speech, files: files, clock: () => time);

  void later(Duration d) => time = time.add(d);

  /// Studies [n] cards of today's queue; every [missEvery]th is missed.
  void study(int n, {int missEvery = 0}) {
    var i = 0;
    for (final id in store.queue().take(n).toList()) {
      later(const Duration(seconds: 6));
      store.review(id, known: missEvery == 0 || ++i % missEvery != 0);
    }
    store.endRound();
  }
}
