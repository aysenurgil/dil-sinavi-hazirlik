import 'package:material_ui/material_ui.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';

import '../logic/session.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'exam.dart';
import 'paywall.dart';
import 'quiz.dart';
import 'round.dart';
import 'words.dart';

/// Every way to move between screens, in one place.
enum WordFilter {
  all('Tümü'), weak('Zayıf'), favourites('Favori'), growing('Pekişiyor'), lasting('Kalıcı'), fresh('Yeni');

  const WordFilter(this.label);
  final String label;
}

Future<void> push(BuildContext c, Widget page) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => page));

Future<void> pushFocus(BuildContext c, Widget page) => Navigator.of(c).push(FocusRoute<void>(page));

void openExam(BuildContext c) => push(c, const ExamPage());
void openPaywall(BuildContext c) => push(c, const PaywallPage());
void openWords(BuildContext c, WordFilter f) => push(c, WordsPage(filter: f));
void openWord(BuildContext c, int id) => push(c, WordPage(id));

/// Opens today's cards, or an extra round when today is done. [only] studies exactly those words.
void openRound(BuildContext c, {List<int>? only}) {
  final s = Scope.read(c);
  final today = only ?? s.queue(), ids = today.isNotEmpty ? today : s.queue(limit: 10);
  if (ids.isEmpty) {
    push(c, const NothingLeftPage());
    return;
  }
  pushFocus(c, RoundScreen(session: Session(s, ids, trackGoal: only == null && today.isNotEmpty)));
}

void openPractice(BuildContext c) => pushFocus(c, QuizScreen.practice(Scope.read(c)));
void openPlacement(BuildContext c) => pushFocus(c, QuizScreen.placement(Scope.read(c)));

class NothingLeftPage extends StatelessWidget {
  const NothingLeftPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), capped = !s.unlimited && s.unseen > 0;
    return SubPage(title: 'Bugünlük bu kadar', footer: capped ? PrimaryButton('Premium\'a Bak', onTap: () => openPaywall(context)) : null, children: [
      Text(
          capped
              ? 'Bugünün yeni kelimelerini bitirdin. Yarın 15 yeni kelime daha açılır. Tekrarların her zaman ücretsiz.'
              : 'Tekrarı gelen kelime kalmadı. Aralık bırakmak hatırlamayı güçlendirir; yarın devam edelim.',
          style: T.body.on(ice.ink2)),
    ]);
  }
}
