/// Pure rules: no clock, no storage, no widgets. The XP rules mirror
/// `submit_reviews` in supabase/migrations so both sides count the same.
library;

import 'dart:math';

const goalChoices = [10, 20, 30, 50];
const freeNewPerDay = 15;
const dailyXpCap = 1000;
const comboBreak = Duration(minutes: 30);

/// Local calendar day as a plain number, safe across daylight-saving changes.
int dayOf(DateTime t) {
  final l = t.toLocal();
  return DateTime.utc(l.year, l.month, l.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
}

DateTime dateOfDay(int day) => DateTime.fromMillisecondsSinceEpoch(day * Duration.millisecondsPerDay, isUtc: true);

/// Monday-based week number.
int weekOf(int day) => (day + 3) ~/ 7;

/// 0 is Monday.
int weekdayOf(int day) => (day + 3) % 7;

int comboMultiplier(int combo) => combo >= 10
    ? 5
    : combo >= 5
        ? 3
        : combo >= 3
            ? 2
            : 1;

int xpFor({required bool known, required int combo, required bool seenToday, required int xpToday}) {
  if (seenToday) return 0;
  final gain = known ? 10 * comboMultiplier(combo) : 2;
  return min(gain, max(0, dailyXpCap - xpToday));
}

/// Going from [level] to the next one costs `1000 + 250 x level` XP.
({int level, int into, int cost}) levelFor(int xp) {
  var level = 1, rest = xp;
  while (rest >= 1000 + 250 * level) {
    rest -= 1000 + 250 * level;
    level++;
  }
  return (level: level, into: rest, cost: 1000 + 250 * level);
}

/// Completed days in a row. One missed day per week is forgiven but not counted;
/// today never breaks a streak because it is not over yet.
int streak(Set<int> completed, int today) {
  var count = 0, day = today;
  int? frozenWeek;
  if (!completed.contains(day)) day--;
  while (true) {
    if (completed.contains(day)) {
      count++;
    } else if (frozenWeek != weekOf(day) && completed.contains(day - 1)) {
      frozenWeek = weekOf(day);
    } else {
      return count;
    }
    day--;
  }
}

typedef Plan = ({int newPerDay, bool reviewOnly, int missed});

/// The daily goal sets the pace: due cards first, new words in the room that is left.
/// The last 14 days before the exam are for review only.
/// [Plan.missed] estimates how many words will not be met before then.
Plan planFor({required int unseen, required int? daysLeft, required int goal, required bool unlimited}) {
  final pace = unlimited ? goal : min(goal, freeNewPerDay);
  if (daysLeft == null || daysLeft < 0) return (newPerDay: pace, reviewOnly: false, missed: 0);
  final learning = daysLeft - 14;
  if (learning <= 0) return (newPerDay: 0, reviewOnly: true, missed: unseen);
  return (newPerDay: pace, reviewOnly: false, missed: max(0, unseen - reachable(goal, pace, learning)));
}

/// New words met in [days] days when reviews share the same daily goal.
/// Fitted to simulated study with 75 to 90 percent recall (see test/pace_test.dart).
int reachable(int goal, int pace, int days) => min(pace * days, (goal * .5 * pow(days, .7)).round());

/// "Know" is tested every [checkEvery]th time; honest users are tested less.
int checkEvery(List<bool> lastChecks) {
  if (lastChecks.length < 5) return 4;
  final right = lastChecks.where((x) => x).length / lastChecks.length;
  return right > .9
      ? 8
      : right < .7
          ? 2
          : 4;
}

/// Interleaves lists: a1, b1, a2, b2, ... without repeats.
List<int> interleave(List<List<int>> lists) {
  final out = <int>{};
  final longest = lists.fold(0, (n, l) => max(n, l.length));
  for (var i = 0; i < longest; i++) {
    for (final l in lists) {
      if (i < l.length) out.add(l[i]);
    }
  }
  return out.toList();
}
