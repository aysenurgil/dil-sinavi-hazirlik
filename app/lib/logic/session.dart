import 'package:flutter/foundation.dart';

import '../data/words.dart';
import 'questions.dart';
import 'store.dart';

typedef Answer = ({Word word, bool known});

/// One round of cards. Holds only what is on screen; every answer is saved at once by [Store].
class Session extends ChangeNotifier {
  Session(this.store, List<int> ids, {this.trackGoal = true})
      : _queue = [for (final id in ids) store.book.words[id]!],
        _before = store.doneToday,
        target = trackGoal ? store.target : ids.length;

  final Store store;
  final List<Word> _queue;
  final int _before, target;

  /// False for extra rounds, which count their own cards instead of the daily goal.
  final bool trackGoal;

  bool flipped = false;
  int xp = 0, combo = 0, best = 0, _sinceCheck = 0;
  final List<Answer> history = [];
  final Set<int> _postponed = {};
  Question? question;
  int? picked;

  Word? get word => _queue.firstOrNull;
  Word? get next => _queue.length > 1 ? _queue[1] : null;
  bool get finished => _queue.isEmpty;
  int get known => history.where((a) => a.known).length;
  int get done => (trackGoal ? _before : 0) + history.length;
  bool get checking => question != null;
  bool canUndo = false;

  void flip() {
    if (checking) return;
    flipped = !flipped;
    notifyListeners();
  }

  /// Returns true when the quick check opened instead of moving on.
  bool answer(bool knows) {
    final w = word;
    if (w == null || checking) return false;
    if (knows && ++_sinceCheck >= store.everyCheck) {
      _sinceCheck = 0;
      question = store.check(w);
      picked = null;
      canUndo = false;
      flipped = false; // The meaning must not show behind the question.
      notifyListeners();
      return true;
    }
    _record(w, knows, check: false);
    return false;
  }

  void pick(int option) {
    if (!checking || picked != null) return;
    picked = option;
    notifyListeners();
  }

  void closeCheck() {
    final q = question, choice = picked;
    if (q == null || choice == null) return;
    question = null;
    picked = null;
    _record(q.word, choice == q.right, check: true);
  }

  void _record(Word w, bool knows, {required bool check}) {
    final r = store.review(w.id, known: knows, check: check);
    xp += r.xp;
    combo = r.combo;
    if (combo > best) best = combo;
    history.add((word: w, known: knows));
    canUndo = !check;
    _queue.removeAt(0);
    flipped = false;
    notifyListeners();
  }

  /// Favourite and see it again at the end of the round (once).
  void favourite() {
    final w = word;
    if (w == null || checking) return;
    store.toggleFavourite(w.id, on: true);
    if (_postponed.add(w.id) && _queue.length > 1) _queue.add(_queue.removeAt(0));
    flipped = false;
    canUndo = false;
    notifyListeners();
  }

  void undo() {
    if (!canUndo || history.isEmpty) return;
    canUndo = false;
    final last = history.last;
    final before = store.db.lastEvent();
    if (store.undo()) {
      history.removeLast();
      xp -= before?.xp ?? 0;
      combo = store.db.lastEvent()?.combo ?? 0;
      _queue.insert(0, last.word);
      flipped = true;
    }
    notifyListeners();
  }
}
