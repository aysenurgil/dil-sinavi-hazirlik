import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoDatePicker, CupertinoDatePickerMode, CupertinoTheme, CupertinoThemeData, CupertinoTextThemeData;
import 'package:material_ui/material_ui.dart' show showModalBottomSheet;
import 'package:flutter/widgets.dart';

import '../data/words.dart';
import '../logic/rules.dart';
import '../logic/store.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'open.dart';

/// Radio list of the eight exams.
class ExamList extends StatelessWidget {
  const ExamList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context);
    return Frost(
      child: Column(children: [
        for (final e in Exam.values)
          ListRow(
            title: e.title,
            subtitle: e.subtitle,
            titleBold: e == s.exam,
            selected: e == s.exam,
            minHeight: 54,
            last: e == Exam.values.last,
            trailing: e == s.exam ? Icon(CupertinoIcons.checkmark_alt, size: 22, color: ice.tint) : const SizedBox(width: 22),
            onTap: () {
              buzz(s);
              s.setExam(e);
            },
          ),
      ]),
    );
  }
}

class DateRow extends StatelessWidget {
  const DateRow({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context);
    return Frost(
      child: Column(children: [
        ListRow(
          leading: const IconTile(CupertinoIcons.calendar, Color(0xFFE5484D)),
          title: 'Sınav tarihi',
          value: s.examDate == null ? 'Henüz belli değil' : longDate(s.examDate!),
          last: s.examDate == null,
          onTap: () => _pickDate(context, s),
        ),
        if (s.examDate != null) ListRow(title: 'Tarihi kaldır', chevron: false, last: true, onTap: () => s.setExamDate(null)),
      ]),
    );
  }

  Future<void> _pickDate(BuildContext context, Store s) async {
    final tomorrow = DateTime(s.now().year, s.now().month, s.now().day + 1);
    var picked = s.examDate != null && s.examDate!.isAfter(tomorrow) ? s.examDate! : tomorrow.add(const Duration(days: 60));
    final ok = await sheet<bool>(
      context,
      title: 'Sınav tarihi',
      child: (c) => Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          height: 200,
          child: CupertinoTheme(
            data: CupertinoThemeData(brightness: Ice.of(c).dark ? Brightness.dark : Brightness.light, textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: T.body.on(Ice.of(c).ink).copyWith(fontSize: 20))),
            child: CupertinoDatePicker(mode: CupertinoDatePickerMode.date, initialDateTime: picked, minimumDate: tomorrow, maximumDate: tomorrow.add(const Duration(days: 1000)), onDateTimeChanged: (d) => picked = d),
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton('Kaydet', onTap: () => Navigator.of(c).pop(true)),
      ]),
    );
    if (ok ?? false) s.setExamDate(picked);
  }
}

/// Half sheet, inset from the edges.
Future<R?> sheet<R>(BuildContext context, {required String title, required Widget Function(BuildContext) child}) => showModalBottomSheet<R>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0x00000000),
      barrierColor: const Color(0x4D0A1932),
      elevation: 0,
      builder: (c) => SafeArea(
        minimum: EdgeInsets.fromLTRB(8, 8, 8, MediaQuery.viewInsetsOf(c).bottom + 8),
        child: Glass(
          radius: BorderRadius.circular(38),
          color: Ice.of(c).sheet,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Semantics(header: true, child: Text(title, style: T.title.on(Ice.of(c).ink))),
              const SizedBox(height: 14),
              child(c),
            ]),
          ),
        ),
      ),
    );

class GoalPicker extends StatelessWidget {
  const GoalPicker({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Günlük hedef', style: T.headline.on(ice.ink))),
      Frost(
        padding: const EdgeInsets.all(5),
        child: Row(children: [
          for (final g in goalChoices)
            Expanded(
              child: Tap(
                onTap: () {
                  buzz(s);
                  s.setGoal(g);
                },
                selected: g == s.goal,
                label: 'Günde $g kelime',
                radius: 21,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: g == s.goal ? Ice.button : null, borderRadius: BorderRadius.circular(21)),
                  child: Text('$g', style: T.headline.on(g == s.goal ? const Color(0xFFFFFFFF) : ice.ink)),
                ),
              ),
            ),
        ]),
      ),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Günde ${s.goal} kelime, yaklaşık ${(s.goal * 8 / 60).ceil()} dakika.', style: T.note.on(ice.ink2))),
    ]);
  }
}

class PlacementRow extends StatelessWidget {
  const PlacementRow({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Frost(
        child: ListRow(
            leading: const IconTile(CupertinoIcons.speedometer, Color(0xFF2E7D6B)),
            title: 'Seviyemi ölç',
            subtitle: '20 soru, yaklaşık 2 dakika. Bildiğin bölümleri sona alırız.',
            last: true,
            onTap: onTap),
      );
}

/// What the plan means in plain words.
class PlanNote extends StatelessWidget {
  const PlanNote({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), p = s.plan, left = s.daysLeft;
    final text = left == null || left < 0
        ? 'Tarih eklersen sınava kadar kaç kelime göreceğini söyleriz.'
        : p.reviewOnly
            ? 'Sınava $left gün var. Son iki hafta yeni kelime yerine tekrar yapıyoruz.'
            : p.missed == 0
                ? 'Sınava $left gün var. Bu hedefle setin yetişiyor, son iki hafta tekrara kalıyor.'
                : 'Sınava $left gün var. Bu hedefle yaklaşık ${roughly(s.unseen - p.missed)} yeni kelime görürsün. Temel kelimeler önce gelir.';
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(text, style: T.sub.on(Ice.of(context).ink2)));
  }
}

class ExamPage extends StatelessWidget {
  const ExamPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context);
    return SubPage(title: 'Sınavım', children: [
      const ExamList(),
      if (s.missingDeck case final d?) Frost(child: ListRow(leading: const IconTile(CupertinoIcons.star_fill, Ice.button), title: s.shop.available ? '${premiumDecks[d]} seti Premium ile gelir' : 'Ortak akademik kelimeler', subtitle: s.shop.available ? 'O zamana kadar ortak akademik kelimeler.' : 'Bu alanın kendi seti henüz yok.', last: true, onTap: s.shop.available ? () => openPaywall(context) : null)),
      const DateRow(),
      const GoalPicker(),
      const PlanNote(),
      if (s.canPlace) PlacementRow(onTap: () => openPlacement(context)),
    ]);
  }
}
