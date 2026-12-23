import 'dart:convert';
import 'dart:math';

import 'package:dilsinavihazirlik/data/backup.dart';
import 'package:dilsinavihazirlik/data/db.dart';
import 'package:dilsinavihazirlik/data/words.dart';
import 'package:dilsinavihazirlik/logic/questions.dart';
import 'package:dilsinavihazirlik/logic/rules.dart';
import 'package:dilsinavihazirlik/logic/session.dart';
import 'package:dilsinavihazirlik/logic/store.dart';
import 'package:dilsinavihazirlik/services/services.dart';
import 'package:dilsinavihazirlik/ui/quality.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('rules', () {
    test('XP follows the combo, repeats and the daily cap', () {
      expect([1, 2, 3, 4, 5, 9, 10, 50].map(comboMultiplier), [1, 1, 2, 2, 3, 3, 5, 5]);
      expect(xpFor(known: true, combo: 1, seenToday: false, xpToday: 0), 10);
      expect(xpFor(known: true, combo: 12, seenToday: false, xpToday: 0), 50);
      expect(xpFor(known: false, combo: 0, seenToday: false, xpToday: 0), 2);
      expect(xpFor(known: true, combo: 12, seenToday: true, xpToday: 0), 0);
      expect(xpFor(known: true, combo: 12, seenToday: false, xpToday: 980), 20);
      expect(xpFor(known: true, combo: 12, seenToday: false, xpToday: 1000), 0);
    });

    test('levels cost more each time', () {
      expect(levelFor(0), (level: 1, into: 0, cost: 1250));
      expect(levelFor(1249).level, 1);
      expect(levelFor(1250), (level: 2, into: 0, cost: 1500));
      expect(levelFor(2750).level, 3);
    });

    test('days are whole calendar days, Monday first', () {
      final monday = dayOf(DateTime(2026, 11, 9, 23, 59));
      expect(weekdayOf(monday), 0);
      expect(dayOf(DateTime(2026, 11, 10, 0, 1)), monday + 1);
      expect(weekOf(monday), weekOf(monday + 6));
      expect(weekOf(monday + 7), weekOf(monday) + 1);
    });

    test('streak forgives one missed day a week and never punishes today', () {
      final mon = dayOf(DateTime(2026, 11, 9));
      expect(streak({}, mon), 0);
      expect(streak({mon}, mon), 1);
      expect(streak({mon - 1, mon - 2}, mon), 2);
      expect(streak({mon + 4, mon + 3, mon + 1, mon}, mon + 4), 4); // Wednesday missed.
      expect(streak({mon + 5, mon + 3, mon + 1}, mon + 5), 2); // Second gap in one week ends it.
      expect(streak({mon + 4, mon + 1}, mon + 4), 1); // Two days in a row are not forgiven.
    });

    test('plan keeps the last two weeks for review and admits what will not fit', () {
      Plan plan(int unseen, int? days, {int goal = 30, bool unlimited = true}) => planFor(unseen: unseen, daysLeft: days, goal: goal, unlimited: unlimited);
      expect(plan(900, null), (newPerDay: 30, reviewOnly: false, missed: 0));
      expect(plan(200, 104), (newPerDay: 30, reviewOnly: false, missed: 0));
      expect(plan(900, 104).missed, inInclusiveRange(450, 600));
      expect(plan(900, 104, goal: 50).missed, lessThan(plan(900, 104).missed));
      expect(plan(900, 34, unlimited: false).newPerDay, freeNewPerDay);
      expect(plan(900, 34, goal: 10, unlimited: false).newPerDay, 10);
      expect(plan(900, 14).reviewOnly, true);
    });

    test('honest users are checked less often', () {
      expect(checkEvery([true, true]), 4);
      expect(checkEvery(List.filled(20, true)), 8);
      expect(checkEvery([for (var i = 0; i < 10; i++) i < 6]), 2);
    });

    test('interleave takes turns without repeats', () => expect(interleave([[1, 2, 3], [9, 2]]), [1, 9, 2, 3]));

    test('reminders fade out and skip a finished day', () {
      final now = DateTime(2026, 11, 14, 19), t = reminderTimes(now, 20 * 60, skipToday: false);
      expect(t.first, DateTime(2026, 11, 14, 20));
      expect(t.length, 11);
      expect({for (final x in t) dayOf(x)}.length, t.length);
      expect(reminderTimes(now, 20 * 60, skipToday: true).first, DateTime(2026, 11, 15, 20));
      expect(reminderTimes(now, 8 * 60, skipToday: false).first, DateTime(2026, 11, 15, 8));
    });
  });

  group('store', () {
    test('an unknown word returns tomorrow and is not shown again today', () {
      final f = Fixture(), id = f.store.queue().first;
      f.store.review(id, known: false);
      expect(f.store.queue(), isNot(contains(id)));
      f.later(const Duration(days: 1));
      expect(f.store.queue().first, id);
    });

    test('a known word comes back later each time and becomes lasting', () {
      final f = Fixture(), id = f.store.queue().first;
      var gap = Duration.zero;
      for (var i = 0; i < 4; i++) {
        f.store.review(id, known: true);
        final next = f.store.cards[id]!.due.difference(f.time);
        expect(next, greaterThan(gap));
        gap = next;
        f.time = f.store.cards[id]!.due.toLocal();
      }
      expect(f.store.cards[id]!.lasting, true);
    });

    test('progress survives a restart', () {
      final f = Fixture()..store.setGoal(10);
      f.store
        ..setExam(Exam.yokdilSaglik)
        ..setExamDate(DateTime(2027, 3, 7));
      f.study(10);
      final xp = f.store.totalXp, s = f.make();
      expect((s.exam, s.goal, s.examDate, s.totalXp, s.doneToday, s.currentStreak), (Exam.yokdilSaglik, 10, DateTime(2027, 3, 7), xp, 10, 1));
    });

    test('free users get 15 new words a day, but only when Premium is on sale', () {
      final free = Fixture(shop: FakeShop(available: true));
      free.study(30);
      expect(free.store.doneToday, 15);
      expect(free.store.queue(limit: 10), isEmpty);
      expect(free.store.doneForToday, true);
      expect(Fixture().store.unlimited, true);
      free.shop.grant(true);
      expect(free.store.queue(limit: 10), hasLength(10));
    });

    test('undo restores the card, the XP and the day', () {
      final f = Fixture(), id = f.store.queue().first;
      f.store.review(id, known: true);
      expect(f.store.undo(), true);
      expect((f.store.cards[id], f.store.totalXp, f.store.doneToday), (null, 0, 0));
      expect(f.store.undo(), false);
      f.store.review(id, known: true);
      f.db.markSynced([f.db.lastEvent()!.id]);
      expect(f.store.undo(), false, reason: 'the server already has it');
    });

    test('combo breaks after a wrong answer or a long pause', () {
      final f = Fixture(), ids = f.store.queue();
      int go(int i, bool k) {
        f.later(const Duration(seconds: 5));
        return f.store.review(ids[i], known: k).combo;
      }

      expect([go(0, true), go(1, true), go(2, false), go(3, true)], [1, 2, 0, 1]);
      f.later(const Duration(minutes: 31));
      expect(go(4, true), 1);
    });

    test('a word missed three times becomes weak', () {
      final f = Fixture(), id = f.store.queue().first;
      for (var i = 0; i < 3; i++) {
        expect(f.store.weak, isEmpty);
        f.store.review(id, known: false);
        f.later(const Duration(days: 1));
      }
      expect(f.store.weak, {id: 3});
    });

    test('every question has three different options and one right answer', () {
      final book = Fixture().store.book, make = QuestionMaker(() => book.words.values, Random(4)), count = {for (final a in Ask.values) a: 0};
      final byLemma = {for (final w in book.words.values) w.lemma: w}, byMeaning = {for (final w in book.words.values) '${w.pos}/${w.tr}': w};
      // The options are random, so every word is drawn several times.
      for (final w in [for (var i = 0; i < 10; i++) ...book.words.values]) {
        for (final q in [make.meaning(w), ?make.synonym(w), ?make.gap(w)]) {
          count.update(q.ask, (n) => n + 1);
          expect(q.options.toSet(), hasLength(3), reason: '${w.lemma} ${q.options}');
          for (final (i, o) in q.options.indexed) {
            if (i == q.right) continue;
            final other = switch (q.ask) { Ask.meaning => byMeaning['${w.pos}/$o'], Ask.synonym => byLemma[o], Ask.gap => null };
            if (q.ask != Ask.gap) expect(QuestionMaker.related(w, other!), false, reason: '${w.lemma}: $o is also right');
          }
          if (q.ask == Ask.synonym) expect(w.synonyms, contains(q.options[q.right]));
          if (q.ask == Ask.gap) {
            expect(q.before + q.options[q.right] + q.after, w.en);
            expect((q.before + q.after).toLowerCase(), isNot(contains(w.lemma.toLowerCase())), reason: w.en);
            final ends = {for (final o in q.options) if (q.options[q.right] == w.lemma) '' else o.substring(o.length - 1)};
            expect(ends, hasLength(1), reason: 'the form gives it away: ${q.options}');
          }
        }
      }
      expect(count[Ask.gap]! / count[Ask.meaning]!, greaterThan(.8), reason: 'most sentences make a gap question');
    });

    test('practice needs ten met words, changes no schedule and rewards a full score', () {
      final f = Fixture()..study(9);
      expect(f.store.practiceReady, 9);
      f.study(4);
      final due = {for (final c in f.store.cards.values) c.wordId: c.due}, xp = f.store.totalXp, q = f.store.practice();
      expect((f.store.practiceReady, q.length, {for (final x in q) x.word.id}.length), (10, 10, 10));
      expect({for (final x in q) x.ask}, {Ask.gap, Ask.synonym});
      f.store.practiceDone(9);
      expect(f.store.perfect, false);
      f.store.practiceDone(10);
      expect((f.make().perfect, f.store.totalXp), (true, xp));
      expect({for (final c in f.store.cards.values) c.wordId: c.due}, due);
    });

    test('the level test moves known words to the end and loses none', () {
      final f = Fixture()..study(3), s = f.store, before = s.book.orderFor(s.exam), p = s.placement();
      expect((p.questions.length, p.bands.length, {for (final q in p.questions) q.word.id}.length), (20, 5, 20));
      for (final (i, q) in p.questions.indexed) {
        expect(p.bands[i ~/ 4], contains(q.word.id));
      }
      // The first fifth fully known, one more word known in the second.
      final moved = s.place(p, [for (var i = 0; i < 20; i++) i < 5]);
      expect(moved, p.bands[0].length + 1);
      expect(s.order.toSet(), before.toSet());
      expect(s.order, hasLength(before.length));
      expect(s.order.sublist(before.length - moved).toSet(), {...p.bands[0], p.questions[4].word.id});
      expect(s.queue().where(p.bands[0].contains), isEmpty);
      expect(f.make().order, s.order);
      expect(s.cards, hasLength(3));
      s.place(p, List.filled(20, false));
      expect(s.order, before);
    });

    test('a backup restores the same progress on another phone', () {
      final a = Fixture()..study(20, missEvery: 4), b = Fixture()..study(5);
      a.store
        ..setExam(Exam.yokdilSaglik)
        ..setExamDate(DateTime(2027, 3, 7))
        ..setGoal(20)
        ..setProfile('  Ada  ', 3)
        ..toggleFavourite(7)
        ..place(a.store.placement(), List.filled(20, true));
      final file = a.store.exportJson();
      b.store.restore(Backup.read(file));
      for (final s in [b.store, b.make()]) {
        expect((s.exam, s.examDate, s.goal, s.name, s.avatar, s.totalXp, s.currentStreak, s.bestCombo), (Exam.yokdilSaglik, DateTime(2027, 3, 7), 20, 'Ada', 3, a.store.totalXp, a.store.currentStreak, a.store.bestCombo));
        expect([s.favourites, s.queue(limit: 30), s.weak, s.later], [{7}, a.store.queue(limit: 30), a.store.weak, a.store.later]);
        expect({for (final c in s.cards.values) (c.wordId, c.due, c.stability, c.lapses)}, {for (final c in a.store.cards.values) (c.wordId, c.due, c.stability, c.lapses)});
      }
      final first = jsonDecode(file) as Map<String, dynamic>, second = jsonDecode(b.store.exportJson()) as Map<String, dynamic>;
      for (final table in ['cards', 'events', 'favs', 'days']) {
        expect(second[table], first[table], reason: 'a second backup holds the same $table');
      }
    });

    test('a damaged or foreign file is refused as a whole', () {
      final f = Fixture()..study(6), good = f.store.exportJson();
      Map<String, dynamic> fresh() => jsonDecode(good) as Map<String, dynamic>;
      final bad = <String, void Function(Map<String, dynamic>)>{
        'other app': (m) => m['app'] = 'x',
        'newer version': (m) => m['version'] = 2,
        'missing table': (m) => m.remove('events'),
        'text for a number': (m) => (m['cards'] as List).first['due'] = 'soon',
        'impossible difficulty': (m) => (m['cards'] as List).first['difficulty'] = 99,
        'unknown state': (m) => (m['cards'] as List).first['state'] = 7,
        'huge xp': (m) => (m['events'] as List).first['xp'] = 999999,
        'odd id': (m) => (m['events'] as List).first['id'] = "x'; drop table cards;",
        'same review twice': (m) => (m['events'] as List).add((m['events'] as List).first),
        'unknown exam': (m) => (m['kv'] as List).add({'k': 'exam', 'v': 'zzz'}),
        'broken list': (m) => (m['kv'] as List).add({'k': 'later', 'v': '[1,"a"]'}),
        'long name': (m) => (m['kv'] as List).add({'k': 'name', 'v': 'a' * 500}),
      };
      for (final e in bad.entries) {
        final m = fresh();
        e.value(m);
        expect(() => Backup.read(jsonEncode(m)), throwsFormatException, reason: e.key);
      }
      for (final text in ['', '[]', '{}', 'null', 'hello', good.substring(0, good.length ~/ 2)]) {
        expect(() => Backup.read(text), throwsFormatException);
      }
      final m = fresh();
      (m['kv'] as List).addAll([{'k': 'account', 'v': 'someone'}, {'k': 'deck_fen', 'v': '[]'}, {'k': 'reminder', 'v': '480'}]);
      expect(Backup.read(jsonEncode(m)).settings.keys, isNot(anyOf(contains('account'), contains('deck_fen'), contains('reminder'))), reason: 'only known settings are taken');
    });

    test('deleting the data also clears the name, the picture and the level test', () async {
      final f = Fixture()..store.setProfile('Ada', 2);
      f.store.place(f.store.placement(), List.filled(20, true));
      await f.store.deleteAccount();
      expect([f.store.name, f.store.avatar, f.store.later, f.make().name], [null, 0, <int>{}, null]);
    });

    test('signing out needs a backup first; deleting clears this phone', () async {
      final f = Fixture(cloud: FakeCloud(email: 'a@example.com'))..study(5);
      f.cloud.online = false;
      await expectLater(f.store.signOut(), throwsA(isA<AppError>()));
      await expectLater(f.store.deleteAccount(), throwsA(isA<AppError>()));
      expect(f.store.totalXp, greaterThan(0));
      f.cloud.online = true;
      await f.store.deleteAccount();
      expect((f.cloud.deleted, f.store.totalXp, f.store.cards.length), (true, 0, 0));
    });

    test('export holds the progress but not our deck texts', () {
      final f = Fixture()..study(3);
      f.db.set('deck_fen', '[]');
      final m = jsonDecode(f.store.exportJson()) as Map;
      expect(m['events'], hasLength(3));
      expect(jsonEncode(m['kv']), isNot(contains('deck_fen')));
    });

    test('a reminder is planned only with permission', () async {
      final f = Fixture();
      f.reminders.allow = false;
      expect(await f.store.setReminder(1200), false);
      expect((f.store.reminder, f.reminders.planned.length), (null, 0));
      f.reminders.allow = true;
      expect(await f.store.setReminder(1200), true);
      expect(f.reminders.planned, isNotEmpty);
    });

    test('every exam has words', () {
      final f = Fixture();
      for (final e in Exam.values) {
        f.store.setExam(e);
        expect(f.store.order.length, greaterThanOrEqualTo(600), reason: e.title);
      }
    });
  });

  group('session', () {
    test('the fourth "know" is checked; a wrong pick counts as unknown', () {
      final f = Fixture(), s = Session(f.store, f.store.queue());
      for (var i = 0; i < 3; i++) {
        expect(s.answer(true), false);
      }
      final w = s.word!;
      s.flip();
      expect(s.answer(true), true);
      expect(s.flipped, false, reason: 'the meaning is hidden during the check');
      expect(s.answer(true), false, reason: 'no second answer while checking');
      s.closeCheck();
      expect(s.checking, true, reason: 'cannot skip the check');
      s
        ..pick((s.question!.right + 1) % 3)
        ..closeCheck();
      expect((s.history.last.known, s.combo, s.canUndo, f.store.cards[w.id]!.lapses), (false, 0, false, 1));
    });

    test('swiping up saves the word and shows it once more at the end', () {
      final f = Fixture(), s = Session(f.store, f.store.queue().take(3).toList()), w = s.word!;
      s.favourite();
      expect((s.word == w, f.store.favourites.contains(w.id), s.history.length), (false, true, 0));
      s
        ..answer(false)
        ..answer(false);
      expect(s.word, w);
      s
        ..favourite()
        ..answer(false);
      expect(s.finished, true);
    });

    test('undo puts the card back on top', () {
      final f = Fixture(), s = Session(f.store, f.store.queue()), w = s.word!;
      s
        ..answer(true)
        ..undo();
      expect((s.word, s.history.length, s.xp, s.combo, s.done), (w, 0, 0, 0, 0));
    });

    test('progress continues from the cards done earlier today', () {
      final f = Fixture()..study(12);
      final s = Session(f.store, f.store.queue());
      expect((s.done, s.target), (12, 30));
    });
  });

  test('kept results are never out of date', () {
    final f = Fixture(), s = f.store, r = Random(5);
    s.finishOnboarding();
    String all(Store s) => [
          s.order.take(80), s.queue(), s.target, s.doneToday, s.weak, s.treasury, s.upcoming, s.currentStreak, s.longestStreak, s.bestCombo, s.everyCheck, s.badges,
        ].join('|');
    for (var i = 0; i < 600; i++) {
      all(s); // Fills what is kept, so a missing reset would show below.
      switch (r.nextInt(14)) {
        case 0:
          s.undo();
        case 1:
          s.endRound();
        case 2:
          f.later(Duration(hours: r.nextInt(40)));
        case 3:
          s.setGoal([10, 20, 30, 50][r.nextInt(4)]);
        case 4:
          s.setExam(Exam.values[r.nextInt(Exam.values.length)]);
        case 5:
          f.shop.grant(r.nextBool());
        default:
          f.later(const Duration(seconds: 5));
          final q = s.queue(limit: 5);
          if (q.isNotEmpty) s.review(q.first, known: r.nextInt(3) > 0, check: r.nextInt(4) == 0);
      }
      expect(all(s), all(f.make()), reason: 'step $i');
    }
  });

  test('two years of daily study stay quick to open and to read', () {
    final f = Fixture(), db = f.store.db, r = Random(1), ids = f.store.book.words.keys.toList(), start = DateTime(2024, 11, 14, 19).toUtc();
    db.transaction(() {
      for (var d = 0; d < 730; d++) {
        final day = start.add(Duration(days: d)).millisecondsSinceEpoch ~/ 86400000;
        for (var i = 0; i < 50; i++) {
          db.addEvent(EventRow(id: '$d-$i', wordId: ids[r.nextInt(ids.length)], rating: r.nextInt(5) == 0 ? 1 : 3, kind: 'swipe', at: start.add(Duration(days: d, seconds: i * 6)), day: day, xp: 10, combo: i % 12));
        }
        db.putDay(day, const DayRow(50, 500, true));
      }
    });
    final clock = Stopwatch()..start(), s = f.make();
    final numbers = [s.queue().length, s.weak.length, s.upcoming, s.badges.length, s.currentStreak];
    // About 20 ms on a computer. The limit is wide because test machines differ; it catches a lost index or a query per word.
    expect(clock.elapsedMilliseconds, lessThan(400), reason: '$numbers');
  });

  group('a slow phone', () {
    const quick = Duration(milliseconds: 6), late = Duration(milliseconds: 30);
    bool run(SlowPhoneWatch w, int frames, bool Function(int) isLate) => [for (var i = 0; i < frames; i++) w.add(quick, isLate(i) ? late : quick)].contains(true);

    test('is noticed when a quarter of the frames is late, not for the first frames or a single hiccup', () {
      final s = Fixture().store;
      expect(run(SlowPhoneWatch(s), 1000, (i) => i < 60), isFalse, reason: 'only the start is slow');
      expect(run(SlowPhoneWatch(s), 1000, (i) => i % 10 == 0), isFalse);
      expect(run(SlowPhoneWatch(s), 1000, (i) => i % 3 == 0), isTrue);
    });

    test('gets the simple look, kept for the next start, but never against the user', () {
      final f = Fixture();
      expect((f.store.simple, f.store.simpleDecided), (false, false));
      f.store.simplify();
      expect((f.make().simple, f.make().simpleDecided), (true, true));
      f.store.setSimple(false);
      f.store.simplify();
      expect((f.make().simple, f.make().simpleDecided), (false, true));
    });
  });
}
