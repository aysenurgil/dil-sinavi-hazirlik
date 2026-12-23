import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

import '../data/words.dart';
import '../logic/rules.dart';
import '../logic/store.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'open.dart';
import 'stats.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), done = s.doneToday, target = s.target, streak = s.currentStreak, wide = isWide(context);
    final height = MediaQuery.sizeOf(context).height;
    // Held sideways the ring gives way, so the button below it stays on the screen.
    final ring = (height - 296).clamp(96.0, wide ? 280.0 : height < 720 ? 168.0 : 216.0);
    final weak = s.weak.length, left = s.daysLeft, plan = s.plan;

    final head = Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(dayDate(s.now()), style: T.sub.bold.on(ice.ink2)),
          Semantics(header: true, child: Text('Bugün', style: T.large.on(ice.ink))),
        ]),
      ),
      Semantics(
        label: '$streak günlük seri',
        excludeSemantics: true,
        child: Glass(
          radius: BorderRadius.circular(22),
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          child: Row(spacing: 5, children: [const Icon(CupertinoIcons.flame_fill, size: 20, color: Color(0xFFF07A13)), Text('$streak', style: T.headline.on(ice.ink))]),
        ),
      ),
    ]);

    return Panes(
      left: [
        head,
        _Week(today: s.today, progress: (d) {
          final row = s.days[d];
          if (row == null) return 0;
          return row.complete ? 1 : (row.words / (d == s.today ? target : s.goal)).clamp(0, .95).toDouble();
        }),
        Center(
          child: Semantics(
            label: 'Bugün $target kelimeden $done tanesi tamam',
            excludeSemantics: true,
            child: Ring(
              value: done / target,
              size: ring,
              stroke: ring * .11,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$done', style: T.large.on(ice.ink).copyWith(fontSize: ring * .3, height: 1.05, letterSpacing: -ring * .012)),
                  SizedBox(width: ring * .56, child: FittedBox(fit: BoxFit.scaleDown, child: Text('$target kelimeden', style: T.sub.on(ice.ink2)))),
                ]),
              ),
            ),
          ),
        ),
        PrimaryButton(s.doneForToday ? 'Bir Tur Daha' : done == 0 ? 'Başla' : 'Devam Et', onTap: () => openRound(context)),
      ],
      right: [
        Frost(
          child: Column(children: [
            ListRow(
              leading: const IconTile(CupertinoIcons.calendar, Color(0xFFE5484D)),
              title: s.exam.title,
              subtitle: s.examDate == null ? 'Sınav tarihini ekle' : longDate(s.examDate!),
              value: left == null ? null : left > 0 ? '$left gün' : left == 0 ? 'Bugün' : 'Geçti',
              chevron: left == null,
              onTap: () => openExam(context),
            ),
            if (plan.missed > 0 && left != null && left > 0)
              ListRow(
                leading: const IconTile(CupertinoIcons.info, Color(0xFF5B6B80)),
                title: plan.reviewOnly ? 'Son iki hafta tekrar zamanı' : 'Temel kelimeler önce',
                subtitle: plan.reviewOnly ? 'Yeni kelime yerine öğrendiklerini pekiştiriyoruz.' : 'Bu hedefle sınava kadar yaklaşık ${roughly(s.unseen - plan.missed)} yeni kelime.',
                onTap: plan.reviewOnly ? null : () => openExam(context),
              ),
            if (s.missingDeck case final deck?)
              ListRow(
                leading: const IconTile(CupertinoIcons.star_fill, Ice.button),
                title: '${premiumDecks[deck]} seti',
                subtitle: 'Şimdilik ortak akademik kelimelerle çalışıyorsun.',
                onTap: s.shop.available ? () => openPaywall(context) : null,
              ),
            ListRow(
              leading: const IconTile(CupertinoIcons.arrow_2_circlepath, Color(0xFFC96A00)),
              title: 'Zayıf kelimeler',
              subtitle: weak == 0 ? 'Şu an seni zorlayan kelime yok' : '$weak kelime seni zorluyor',
              onTap: () => openWords(context, WordFilter.weak),
            ),
            ListRow(
              leading: const IconTile(CupertinoIcons.square_pencil_fill, Color(0xFF4A5BC0)),
              title: 'Sınav soruları',
              subtitle: s.practiceReady < Store.practiceSize ? '${Store.practiceSize} kelime çalışınca açılır (${s.practiceReady} / ${Store.practiceSize})' : 'Boşluk doldurma ve yakın anlam, ${Store.practiceSize} soru',
              onTap: s.practiceReady < Store.practiceSize ? null : () => openPractice(context),
            ),
            ListRow(
              leading: const IconTile(CupertinoIcons.textformat, Ice.button),
              title: s.dailyWord.lemma,
              english: true,
              subtitle: 'Günün kelimesi: ${s.dailyWord.tr}',
              trailing: Icon(CupertinoIcons.speaker_2_fill, size: 21, color: ice.tint),
              onTap: () => s.speech.say(s.dailyWord.lemma),
              last: true,
            ),
          ]),
        ),
        if (wide) const StudyCard(),
      ],
    );
  }
}

class _Week extends StatelessWidget {
  const _Week({required this.today, required this.progress});
  final int today;
  final double Function(int day) progress;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), monday = today - weekdayOf(today);
    return Row(children: [
      for (var i = 0; i < 7; i++)
        Expanded(
          child: Semantics(
            label: '${shortDays[i]}, ${progress(monday + i) >= 1 ? 'tamam' : monday + i > today ? 'gelecek' : 'eksik'}',
            excludeSemantics: true,
            child: Column(spacing: 6, children: [
              Text(dayInitials[i], textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4), style: T.note.bold.on(monday + i == today ? ice.tint : ice.ink2)),
              Ring(value: progress(monday + i), size: 32, stroke: 5),
            ]),
          ),
        ),
    ]);
  }
}
