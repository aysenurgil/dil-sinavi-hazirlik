import 'dart:convert';

import 'package:dilsinavihazirlik/data/words.dart';
import 'package:dilsinavihazirlik/logic/rules.dart';
import 'package:dilsinavihazirlik/logic/session.dart';
import 'package:dilsinavihazirlik/logic/store.dart';
import 'package:dilsinavihazirlik/services/services.dart';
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

    test('quick check offers one right meaning and two of the same kind', () {
      final f = Fixture();
      // The options are random, so every word is drawn several times.
      for (final w in [for (var i = 0; i < 10; i++) ...f.store.book.words.values]) {
        final o = f.store.checkOptions(w);
        expect(o, contains(w));
        expect(o, hasLength(3), reason: w.lemma);
        expect(o.every((x) => x.pos == w.pos), true, reason: w.lemma);
        final meanings = [for (final x in o) ...{for (final m in x.tr.split(',')) m.trim()}];
        expect(meanings.toSet(), hasLength(meanings.length), reason: '${w.lemma}: $meanings');
      }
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
        ..pick(s.options!.firstWhere((o) => o.id != w.id))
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
}
