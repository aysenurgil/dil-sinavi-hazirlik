import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

import '../logic/questions.dart';
import '../logic/session.dart' show Answer;
import '../logic/store.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'open.dart';
import 'question.dart';
import 'round.dart';

/// Questions one after another. Practice explains every answer; the level test only listens.
class QuizScreen extends StatefulWidget {
  const QuizScreen._(this.questions, this.placement);
  factory QuizScreen.practice(Store s) => QuizScreen._(s.practice(), null);
  factory QuizScreen.placement(Store s) {
    final p = s.placement();
    return QuizScreen._(p.questions, p);
  }

  final List<Question> questions;
  final Placement? placement;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final List<Answer> _answers = [];
  int? _picked;
  int _moved = 0;

  bool get _testing => widget.placement != null;
  List<Question> get _all => widget.questions;

  void _pick(int i) {
    final s = Scope.read(context), right = i == _all[_answers.length].right;
    buzz(s, strong: !_testing && !right);
    if (_testing) return _next(right);
    setState(() => _picked = i);
  }

  void _next(bool right) {
    final s = Scope.read(context);
    setState(() {
      _answers.add((word: _all[_answers.length].word, known: right));
      _picked = null;
    });
    if (_answers.length < _all.length) return;
    final placement = widget.placement;
    placement == null ? s.practiceDone(_answers.where((a) => a.known).length) : _moved = s.place(placement, [for (final a in _answers) a.known]);
  }

  /// Leaves this screen and opens a round of cards in its place.
  void _study([List<int>? only]) {
    final nav = Navigator.of(context)..pop();
    WidgetsBinding.instance.addPostFrameCallback((_) => openRound(nav.context, only: only));
  }

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), finished = _answers.length == _all.length;
    return ColoredBox(
      color: ice.bg,
      child: Stack(children: [
        const Positioned.fill(child: IceBackground()),
        if (!_testing && finished && _answers.every((a) => a.known)) const Positioned.fill(child: Celebration()),
        Positioned.fill(child: SlideSwitch(index: finished ? 1 : 0, axis: Axis.vertical, child: finished ? _result(context) : _question(context))),
      ]),
    );
  }

  Widget _question(BuildContext context) {
    final ice = Ice.of(context), safe = MediaQuery.paddingOf(context), n = _answers.length, q = _all[n], w = q.word, picked = _picked, done = picked != null;
    final right = picked == q.right, short = MediaQuery.sizeOf(context).height < 720;
    return Sides(child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, safe.top + 14, 20, 0),
            child: Row(spacing: 14, children: [
              RoundGlass(icon: CupertinoIcons.xmark, label: _testing ? 'Testi kapat' : 'Soruları kapat', onTap: () => Navigator.of(context).maybePop()),
              Expanded(flex: 4, child: ProgressBar(value: n / _all.length, label: 'Soru ${n + 1}, toplam ${_all.length}')),
              Flexible(child: ExcludeSemantics(child: FittedBox(fit: BoxFit.scaleDown, child: Text('${n + 1} / ${_all.length}', style: T.sub.bold.on(ice.ink2))))),
            ]),
          ),
          Expanded(
            child: SlideSwitch(index: n, child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, short ? 18 : 40, 20, 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 18, children: [
                Frost(
                  radius: 38,
                  padding: const EdgeInsets.all(26),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
                    Semantics(header: true, child: Text(q.prompt, style: (q.ask == Ask.gap ? T.sub.bold : T.title).on(q.ask == Ask.gap ? ice.ink2 : ice.ink))),
                    if (q.ask == Ask.gap) ...[
                      GapSentence(q, filled: done),
                      Text(w.enTr, style: T.sub.on(ice.ink2)),
                    ] else
                      Text(w.pos, style: T.sub.on(ice.ink2)),
                  ]),
                ),
                OptionList(q, picked: picked, onPick: _pick),
                if (done)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [
                        Text(right ? 'Doğru' : 'Doğrusu: ${q.options[q.right]}', style: T.headline.on(right ? ice.tint : ice.no)),
                        Text('${w.lemma}: ${w.tr}', style: T.body.on(ice.ink)),
                        if (w.synonyms.isNotEmpty) Text('Eş anlamlı: ${w.synonyms.join(', ')}', style: T.sub.on(ice.ink2)),
                      ]),
                    ),
                  ),
              ]),
            )),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, safe.bottom + 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: _testing
                  ? GlassButton('Bilmiyorum', onTap: () => _next(false))
                  : done
                      ? PrimaryButton('Devam Et', onTap: () => _next(right))
                      : const SizedBox(width: double.infinity),
            ),
          ),
        ]),
      ),
    ));
  }

  Widget _result(BuildContext context) {
    final ice = Ice.of(context), right = _answers.where((a) => a.known).length, missed = [for (final a in _answers) if (!a.known) a.word.id];
    final text = _testing
        ? _moved == 0
            ? 'Kelimelere baştan başlıyoruz.'
            : '$_moved kelimeyi sona aldık. Önce bilmediklerini göreceksin; hiçbir kelime silinmedi.'
        : missed.isEmpty
            ? 'Tam puan. Hepsini bildin.'
            : 'Bu sorular tekrar planını değiştirmez. Yanlışlarını istersen şimdi kartlarla çalış.';
    return Panes(nav: false, centered: true, left: [
      Center(
        child: Semantics(
          label: '${_all.length} sorudan $right doğru',
          excludeSemantics: true,
          child: Ring(value: right / _all.length, size: 168, stroke: 18, child: FittedBox(fit: BoxFit.scaleDown, child: Text('$right / ${_all.length}', style: T.large.on(ice.ink)))),
        ),
      ),
      Semantics(header: true, child: Text(_testing ? 'Test bitti' : 'Prova bitti', textAlign: TextAlign.center, style: T.large.on(ice.ink))),
      Text(text, textAlign: TextAlign.center, style: T.body.on(ice.ink2)),
      if (_testing) PrimaryButton('Kartlara Başla', onTap: _study) else if (missed.isNotEmpty) PrimaryButton('Yanlışları Çalış', onTap: () => _study(missed)),
      LinkButton('Bitti', onTap: () => Navigator.of(context).pop()),
    ], right: [
      HistoryCard(_answers, limit: _answers.length, missed: 'Yanlış'),
    ]);
  }
}
