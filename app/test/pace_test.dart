import 'dart:math';

import 'package:dilsinavihazirlik/logic/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Studies every day for 60 days as a made-up student and compares the result with the estimate the app shows.
void main() {
  for (final goal in [10, 20, 30]) {
    test('the estimate for $goal words a day is close to simulated study', () {
      var met = 0;
      for (final recall in [.75, .9]) {
        final r = Random(1), f = Fixture()..store.setGoal(goal);
        for (var d = 1; d <= 60; d++) {
          for (final id in f.store.queue()) {
            f.later(const Duration(seconds: 5));
            f.store.review(id, known: r.nextDouble() < (f.store.cards.containsKey(id) ? recall : .4));
          }
          expect(f.store.doneToday, goal, reason: 'the day is always full');
          f.time = DateTime(2026, 11, 14 + d, 19);
        }
        met += f.store.cards.length;
      }
      expect(reachable(goal, goal, 60) / (met / 2), inInclusiveRange(.75, 1.25));
    });
  }
}
