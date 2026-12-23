import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:uuid/uuid.dart';

import '../data/db.dart';
import '../data/words.dart';
import '../services/services.dart';
import 'rules.dart';

typedef ReviewResult = ({int xp, int combo});
typedef Badge = ({String mark, String label, bool earned});

/// The app's single source of truth: settings, words, progress.
class Store extends ChangeNotifier {
  Store({required this.db, required this.book, required this.cloud, required this.shop, required this.reminders, required this.speech, DateTime Function()? clock})
      : now = clock ?? DateTime.now {
    final s = db.settings();
    onboarded = s['onboarded'] == '1';
    exam = Exam.byId(s['exam']);
    examDate = s['exam_date'] == null ? null : DateTime.tryParse(s['exam_date']!);
    goal = int.tryParse(s['goal'] ?? '') ?? 30;
    reminder = int.tryParse(s['reminder'] ?? '');
    haptics = s['haptics'] != '0';
    inLeague = s['in_league'] != '0';
    rounds = int.tryParse(s['rounds'] ?? '') ?? 0;
    _loadPremiumDecks(s);
    _load();
    shop.addListener(_shopChanged);
    cloud.addListener(_cloudChanged);
  }

  final Db db;
  final WordBook book;
  final Cloud cloud;
  final Shop shop;
  final Reminders reminders;
  final Speech speech;
  final DateTime Function() now;

  late bool onboarded, haptics, inLeague;
  late Exam exam;
  DateTime? examDate;
  late int goal, rounds;

  /// Minutes after midnight, or null when off.
  int? reminder;

  late Map<int, CardRow> cards;
  late Set<int> favourites;
  late Map<int, DayRow> days;
  String? syncError;
  bool syncing = false;

  // Learning steps are empty on purpose: an unknown word comes back tomorrow, not in ten minutes.
  static final _scheduler = fsrs.Scheduler(learningSteps: const [], relearningSteps: const [], enableFuzzing: false);
  static const _uuid = Uuid();
  final _random = Random();

  void _load() {
    cards = db.cards();
    favourites = db.favourites();
    days = db.days();
  }

  @override
  void dispose() {
    shop.removeListener(_shopChanged);
    cloud.removeListener(_cloudChanged);
    super.dispose();
  }

  // ---------- Settings ----------
  int get today => dayOf(now());
  int? get daysLeft => examDate == null ? null : dayOf(examDate!) - today;

  void setExam(Exam e) => _save(() => exam = e, 'exam', e.id);
  void setExamDate(DateTime? d) => _save(() => examDate = d, 'exam_date', d == null ? null : '${d.year}-${_two(d.month)}-${_two(d.day)}');
  void setGoal(int g) => _save(() => goal = g, 'goal', '$g');
  void setHaptics(bool on) => _save(() => haptics = on, 'haptics', on ? '1' : '0');
  void setInLeague(bool on) {
    _save(() => inLeague = on, 'in_league', on ? '1' : '0');
    syncNow();
  }

  void finishOnboarding() => _save(() => onboarded = true, 'onboarded', '1');

  Future<bool> setReminder(int? minutes) async {
    if (minutes != null && !await reminders.askPermission()) return false;
    _save(() => reminder = minutes, 'reminder', minutes?.toString());
    await planReminders();
    return true;
  }

  Future<void> planReminders() => reminders.schedule(reminder == null ? const [] : reminderTimes(now(), reminder!, skipToday: days[today]?.complete ?? false));

  void _save(VoidCallback change, String key, String? value) {
    change();
    db.set(key, value);
    notifyListeners();
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  // ---------- Study plan ----------
  /// No daily limit while there is no way to buy Premium.
  bool get unlimited => shop.premium || !shop.available;

  List<int> get order => book.orderFor(exam);
  String? get missingDeck => exam.decks.where((d) => premiumDecks.containsKey(d) && !book.decks.containsKey(d)).firstOrNull;
  int get unseen => order.where((id) => !cards.containsKey(id)).length;
  Plan get plan => planFor(unseen: unseen, daysLeft: daysLeft, goal: goal, unlimited: unlimited);

  int get doneToday => db.wordsOn(today).length;

  /// Due cards first, oldest first; then new words within today's allowance.
  List<int> queue({int? limit}) {
    final day = today, seen = db.wordsOn(day);
    final room = limit ?? max(0, goal - seen.length);
    final due = [for (final c in cards.values) if (!seen.contains(c.wordId) && dayOf(c.due) <= day && book.words.containsKey(c.wordId)) c]
      ..sort((a, b) => a.due.compareTo(b.due));
    final out = [for (final c in due.take(room)) c.wordId];

    final met = db.newOn(day), p = plan;
    var allowance = p.newPerDay - met; // Due cards already took their part of [room].
    if (limit != null || (p.reviewOnly && out.isEmpty)) allowance = unlimited ? room : freeNewPerDay - met;
    final fresh = max(0, min(room - out.length, allowance));
    if (fresh > 0) out.addAll(order.where((id) => !cards.containsKey(id) && !seen.contains(id)).take(fresh));
    return out;
  }

  /// Today's target: the chosen goal, or less when there is not that much to study.
  int get target => max(1, min(goal, doneToday + queue().length));
  bool get doneForToday => days[today]?.complete ?? false;

  // ---------- Reviews ----------
  ({CardRow? before, EventRow event})? _last;

  ReviewResult review(int wordId, {required bool known, bool check = false}) {
    final at = now().toUtc(), day = dayOf(at), before = cards[wordId], prev = db.lastEvent();
    final fresh = prev != null && at.difference(prev.at) <= comboBreak;
    final combo = known ? (fresh ? prev.combo : 0) + 1 : 0;
    final xp = xpFor(known: known, combo: combo, seenToday: db.wordsOn(day).contains(wordId), xpToday: db.xpOn(day));

    final r = _scheduler.reviewCard(before?.toFsrs() ?? fsrs.Card(cardId: wordId, due: at), known ? fsrs.Rating.good : fsrs.Rating.again, reviewDateTime: at).card;
    final after = CardRow(wordId: wordId, due: r.due, stability: r.stability!, difficulty: r.difficulty!, state: r.state.value, reps: (before?.reps ?? 0) + 1,
        lapses: (before?.lapses ?? 0) + (known ? 0 : 1), lastReview: at, updatedAt: at);
    final event = EventRow(id: _uuid.v4(), wordId: wordId, rating: known ? 3 : 1, kind: check ? 'check' : 'swipe', at: at, day: day, xp: xp, combo: combo);
    db.transaction(() {
      db.putCard(after);
      db.addEvent(event);
      _saveDay(day);
    });
    cards[wordId] = after;
    _last = (before: before, event: event);
    return (xp: xp, combo: combo);
  }

  /// Takes back the latest review, unless it has already been uploaded.
  bool undo() {
    final last = _last;
    if (last == null) return false;
    _last = null;
    return db.transaction(() {
      if (!db.removeEvent(last.event.id)) return false;
      if (last.before == null) {
        db.deleteCard(last.event.wordId);
        cards.remove(last.event.wordId);
      } else {
        db.putCard(last.before!);
        cards[last.event.wordId] = last.before!;
      }
      _saveDay(last.event.day, undone: true);
      return true;
    });
  }

  /// A finished day stays finished, also when part of it was studied on another phone.
  void _saveDay(int day, {bool finished = false, bool undone = false}) {
    final words = db.wordsOn(day).length, xp = db.xpOn(day), old = undone ? null : days[day];
    final row = DayRow(max(words, old?.words ?? 0), max(xp, old?.xp ?? 0), words >= goal || finished || (old?.complete ?? false));
    db.putDay(day, row);
    days[day] = row;
  }

  /// Called when a round ends or is closed.
  void endRound() {
    final day = today;
    if (db.wordsOn(day).isNotEmpty) _saveDay(day, finished: queue().isEmpty);
    _last = null;
    rounds++;
    db.set('rounds', '$rounds');
    notifyListeners();
    planReminders();
    syncNow();
  }

  void toggleFavourite(int wordId, {bool? on}) {
    final value = on ?? !favourites.contains(wordId);
    value ? favourites.add(wordId) : favourites.remove(wordId);
    db.setFavourite(wordId, value);
    notifyListeners();
  }

  int get everyCheck => checkEvery(db.lastChecks(20));

  /// The right meaning plus two of the same kind, shuffled. No two options share a meaning.
  List<Word> checkOptions(Word w) {
    final options = [w];
    for (final o in book.words.values.where((o) => o.pos == w.pos).toList()..shuffle(_random)) {
      if (options.length == 3) break;
      if (options.every((x) => !_shares(o.tr, x.tr))) options.add(o);
    }
    return options..shuffle(_random);
  }

  static bool _shares(String a, String b) {
    final x = a.split(',').map((s) => s.trim()).toSet();
    return b.split(',').any((s) => x.contains(s.trim()));
  }

  // ---------- Numbers for the screens ----------
  int get totalXp => days.values.fold(0, (n, d) => n + d.xp);
  int get currentStreak => streak({for (final e in days.entries) if (e.value.complete) e.key}, today);

  /// The word of the day never needs a connection.
  Word get dailyWord {
    final list = order;
    return book.words[list[today % list.length]]!;
  }

  /// Weak word ids with how often they were missed.
  Map<int, int> get weak {
    final out = {for (final e in db.misses(now().subtract(const Duration(days: 30))).entries) if (book.words.containsKey(e.key)) e.key: e.value};
    for (final c in cards.values) {
      if (c.difficulty >= 8 && c.lapses >= 3 && !c.lasting && book.words.containsKey(c.wordId)) out.putIfAbsent(c.wordId, () => c.lapses);
    }
    return out;
  }

  ({int lasting, int growing, int fresh}) get treasury {
    var lasting = 0, growing = 0, fresh = 0;
    for (final id in order) {
      final c = cards[id];
      c == null
          ? fresh++
          : c.lasting
              ? lasting++
              : growing++;
    }
    return (lasting: lasting, growing: growing, fresh: fresh);
  }

  ({int tomorrow, int threeDays, int week}) get upcoming {
    final t = today;
    int within(int n) => cards.values.where((c) => dayOf(c.due) <= t + n && book.words.containsKey(c.wordId)).length;
    return (tomorrow: within(1), threeDays: within(3), week: within(7));
  }

  int get bestCombo => db.bestCombo();

  List<Badge> get badges {
    final s = _longestStreak(), met = cards.length, t = treasury, all = t.lasting + t.growing + t.fresh;
    return [
      (mark: '7', label: '7 gün', earned: s >= 7),
      (mark: '500', label: '500 kelime', earned: met >= 500),
      (mark: '1B', label: '1.000 kelime', earned: met >= 1000),
      (mark: '×10', label: '10 kombo', earned: bestCombo >= 10),
      (mark: '30', label: '30 gün', earned: s >= 30),
      (mark: '%90', label: 'Set uzmanı', earned: all > 0 && t.lasting >= all * .9),
    ];
  }

  int _longestStreak() {
    final done = {for (final e in days.entries) if (e.value.complete) e.key};
    return done.fold(0, (best, d) => done.contains(d + 1) ? best : max(best, streak(done, d)));
  }

  // ---------- Premium decks ----------
  void _loadPremiumDecks(Map<String, String> s) {
    for (final d in premiumDecks.keys) {
      final json = s['deck_$d'];
      if (json != null && unlimited) book.addDeck(d, [for (final l in jsonDecode(json) as List) Word.fromList(l as List)]);
    }
  }

  void _shopChanged() {
    if (unlimited) {
      _loadPremiumDecks(db.settings());
      if (shop.premium) downloadMissingDeck();
    } else {
      premiumDecks.keys.forEach(book.removeDeck);
    }
    notifyListeners();
  }

  Future<void> downloadMissingDeck() async {
    final deck = missingDeck;
    if (deck == null || cloud.userId == null) return;
    try {
      final words = await cloud.downloadDeck(deck);
      if (words.isEmpty) return;
      db.set('deck_$deck', jsonEncode([for (final w in words) w.toList()]));
      book.addDeck(deck, words);
      notifyListeners();
    } on AppError catch (e) {
      syncError = e.message;
      notifyListeners();
    }
  }

  // ---------- Account ----------
  void _cloudChanged() {
    notifyListeners();
    if (cloud.signedIn) syncNow();
  }

  Future<bool> syncNow() async {
    if (!cloud.signedIn || syncing) return false;
    syncing = true;
    try {
      await cloud.sync(db, (exam: exam, examDate: examDate, goal: goal, inLeague: inLeague), now: now());
      _load();
      syncError = null;
      return true;
    } on AppError catch (e) {
      syncError = e.message;
      return false;
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  /// Progress is safe on the server before it leaves this phone.
  Future<void> signOut() async {
    if (!await syncNow()) throw const AppError('İlerlemen henüz yedeklenmedi. İnternete bağlanıp tekrar dene.');
    await cloud.signOut();
    _erase();
  }

  Future<void> deleteAccount() async {
    if (cloud.userId != null) await cloud.deleteAccount();
    _erase();
  }

  void _erase() {
    db.eraseProgress();
    for (final k in ['account', 'pulled_at', 'rounds']) {
      db.set(k, null);
    }
    rounds = 0;
    _last = null;
    _load();
    planReminders();
    notifyListeners();
  }

  String exportJson() => const JsonEncoder.withIndent(' ').convert(db.export());
}

/// A reminder a day for a week, then one a week for a month, then silence:
/// someone who left is not chased. Opening the app plans it all again.
List<DateTime> reminderTimes(DateTime now, int minutes, {required bool skipToday}) {
  final out = <DateTime>[];
  for (final offset in [0, 1, 2, 3, 4, 5, 6, 7, 14, 21, 28]) {
    if (offset == 0 && skipToday) continue;
    final t = DateTime(now.year, now.month, now.day + offset, minutes ~/ 60, minutes % 60);
    if (t.isAfter(now)) out.add(t);
  }
  return out;
}
