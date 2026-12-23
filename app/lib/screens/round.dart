import 'dart:async';
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/words.dart';
import '../logic/rules.dart';
import '../logic/session.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'open.dart';

enum Way { know, unknown, favourite }

/// A round of cards, from the first swipe to the summary.
class RoundScreen extends StatefulWidget {
  const RoundScreen({super.key, required this.session, this.onClose});
  final Session session;
  final VoidCallback? onClose;
  @override
  State<RoundScreen> createState() => _RoundScreenState();
}

class _RoundScreenState extends State<RoundScreen> {
  final _card = GlobalKey<SwipeCardState>();
  Timer? _undoTimer;
  bool _undoVisible = false, _ended = false;

  Session get s => widget.session;

  @override
  void initState() {
    super.initState();
    s.addListener(_changed);
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    s.removeListener(_changed);
    if (!_ended && s.history.isNotEmpty) scheduleMicrotask(s.store.endRound);
    super.dispose();
  }

  void _changed() {
    if (s.finished && !_ended) {
      _ended = true;
      _undoTimer?.cancel();
      if (!MediaQuery.of(context).accessibleNavigation) buzz(s.store, strong: true);
      s.store.endRound();
    }
    setState(() {});
  }

  void _act(Way way) {
    switch (way) {
      case Way.favourite:
        buzz(s.store);
        s.favourite();
        _say('Favorilere eklendi');
      case Way.know || Way.unknown:
        final before = s.combo, checking = s.answer(way == Way.know);
        if (checking) return;
        buzz(s.store, strong: const {3, 5, 10}.contains(s.combo) && s.combo > before);
        _undoTimer?.cancel();
        _undoVisible = s.canUndo;
        _undoTimer = Timer(const Duration(seconds: 5), () {
          if (mounted) setState(() => _undoVisible = false);
        });
    }
  }

  void _say(String text) => SemanticsService.sendAnnouncement(View.of(context), text, TextDirection.ltr);

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    if (s.finished) return DoneScreen(session: s);
    return ColoredBox(
      color: ice.bg,
      child: Stack(children: [
        const Positioned.fill(child: IceBackground()),
        Positioned.fill(child: isWide(context) ? _wide(context) : _narrow(context)),
        if (s.checking) Positioned.fill(child: QuickCheck(session: s)),
      ]),
    );
  }

  Widget _narrow(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, safe.top + 14, 20, safe.bottom + 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(children: [_bar(context), _score(context), Expanded(child: _stack(context)), const SizedBox(height: 26), _controls(context)]),
        ),
      ),
    );
  }

  Widget _wide(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final (l, r) = Panes.split(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: EdgeInsets.fromLTRB(24, safe.top + 24, 12, safe.bottom + 36), child: SizedBox(width: l - 36, child: _stack(context))),
      Padding(
        padding: EdgeInsets.fromLTRB(12, safe.top + 24, 24, safe.bottom + 24),
        child: SizedBox(
          width: r - 36,
          child: _tight(context)
              ? SingleChildScrollView(child: Column(children: [_bar(context), _score(context), _controls(context)]))
              : Column(children: [_bar(context), _score(context), Expanded(child: HistoryCard(s.history)), const SizedBox(height: 24), _controls(context)]),
        ),
      ),
    ]);
  }

  Widget _bar(BuildContext context) {
    final ice = Ice.of(context);
    return Row(children: [
      RoundGlass(icon: CupertinoIcons.xmark, label: 'Turu kapat', onTap: () => widget.onClose != null ? widget.onClose!() : Navigator.of(context).maybePop()),
      const SizedBox(width: 14),
      Expanded(
        flex: 4,
        child: Semantics(
          label: '${s.target} karttan ${s.done} tanesi tamam',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Container(
              height: 6,
              color: ice.fill,
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: Duration(milliseconds: still(context) ? 0 : 500),
                curve: Curves.easeOutCubic,
                widthFactor: (s.done / s.target).clamp(0, 1),
                heightFactor: 1,
                child: DecoratedBox(decoration: BoxDecoration(color: ice.tint, borderRadius: BorderRadius.circular(3))),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 14),
      Flexible(child: ExcludeSemantics(child: FittedBox(fit: BoxFit.scaleDown, child: Text('${s.done} / ${s.target}', style: T.sub.bold.on(ice.ink2))))),
    ]);
  }

  Widget _score(BuildContext context) {
    final ice = Ice.of(context), mult = comboMultiplier(s.combo);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: _tight(context) ? 44 : 62),
      child: Center(heightFactor: 1, child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
        Text('${s.xp} XP', style: T.sub.bold.on(ice.ink2)),
        if (mult > 1)
          TweenAnimationBuilder<double>(
            key: ValueKey(s.combo),
            tween: Tween(begin: still(context) ? 1 : .8, end: 1),
            duration: Duration(milliseconds: still(context) ? 0 : 400),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: ice.soft, borderRadius: BorderRadius.circular(14)),
              child: Text('${s.combo} kombo, $mult kat', style: T.sub.bold.on(ice.tint)),
            ),
          ),
      ])),
    );
  }

  Widget _stack(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        const Positioned(left: 22, right: 22, top: 14, bottom: -12, child: ExcludeSemantics(child: Opacity(opacity: .6, child: Frost(radius: 38, child: SizedBox.expand())))),
        Positioned.fill(child: SwipeCard(key: _card, session: s, onAct: _act)),
      ]);

  /// Large text on a short screen: the word comes first, the gesture hint goes.
  static bool _tight(BuildContext c) => MediaQuery.sizeOf(c).height / MediaQuery.textScalerOf(c).scale(1) < 520;

  Widget _controls(BuildContext context) {
    final ice = Ice.of(context), undo = _undoVisible && s.canUndo;
    return Column(spacing: 6, children: [
      s.flipped
          ? Row(spacing: 12, children: [
              Expanded(child: GlassButton('Bilmiyorum', icon: CupertinoIcons.xmark, iconColor: ice.no, onTap: () => _card.currentState?.throwTo(Way.unknown))),
              Expanded(child: GlassButton('Biliyorum', icon: CupertinoIcons.checkmark_alt, onTap: () => _card.currentState?.throwTo(Way.know))),
            ])
          : PrimaryButton('Anlamını Göster', onTap: s.flip),
      if (undo || !_tight(context)) ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: undo
            ? LinkButton('Son kartı geri al', onTap: () {
                s.undo();
                setState(() => _undoVisible = false);
              })
            : Center(heightFactor: 1, child: Text('Sağa: biliyorum. Sola: bilmiyorum. Yukarı: favori.', textAlign: TextAlign.center, style: T.note.on(ice.ink2))),
      ),
    ]);
  }
}

// ---------- The card ----------

/// Follows the finger. While dragging only one transform changes; the card itself is not rebuilt.
class SwipeCard extends StatefulWidget {
  const SwipeCard({super.key, required this.session, required this.onAct});
  final Session session;
  final void Function(Way) onAct;
  @override
  State<SwipeCard> createState() => SwipeCardState();
}

class SwipeCardState extends State<SwipeCard> with TickerProviderStateMixin {
  late final _x = AnimationController.unbounded(vsync: this), _y = AnimationController.unbounded(vsync: this);
  late final _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);
  late final _move = Listenable.merge([_x, _y, _enter]);
  bool _flying = false;
  int? _shown;

  Session get s => widget.session;
  Size get _size => (context.findRenderObject()! as RenderBox).size;

  @override
  void dispose() {
    _x.dispose();
    _y.dispose();
    _enter.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SwipeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shown != s.word?.id) _enter.value = 1;
  }

  void _update(DragUpdateDetails d) {
    if (_flying || s.checking) return;
    _x.value += d.delta.dx;
    _y.value += d.delta.dy;
  }

  Future<void> _end(DragEndDetails d) async {
    if (_flying || s.checking) return;
    final v = d.velocity.pixelsPerSecond, w = _size.width, x = _x.value, y = _y.value;
    final sideways = x.abs() > w * .24 || (v.dx.abs() > 900 && v.dx * x > 0 && x.abs() > 24);
    final up = -y > _size.height * .22 || (v.dy < -1100 && y < -30);
    if (sideways && x.abs() >= y.abs() * .8) return _fly(x > 0 ? Way.know : Way.unknown, v);
    if (up) return _fly(Way.favourite, v);
    _return(v);
  }

  void _return([Offset v = Offset.zero]) {
    if (still(context)) {
      _x.value = _y.value = 0;
      return;
    }
    const spring = SpringDescription(mass: 1, stiffness: 320, damping: 26);
    _x.animateWith(SpringSimulation(spring, _x.value, 0, v.dx));
    _y.animateWith(SpringSimulation(spring, _y.value, 0, v.dy));
  }

  /// Used by the buttons and by screen readers.
  void throwTo(Way way) {
    if (!_flying && !s.checking) _fly(way, Offset.zero);
  }

  Future<void> _fly(Way way, Offset v) async {
    _flying = true;
    final size = _size;
    if (!still(context)) {
      const time = Duration(milliseconds: 260), curve = Curves.easeOutCubic;
      final target = switch (way) { Way.know => size.width * 1.4, Way.unknown => -size.width * 1.4, Way.favourite => _x.value };
      final a = _x.animateTo(target, duration: time, curve: curve);
      final b = _y.animateTo(way == Way.favourite ? -size.height * 1.3 : _y.value + v.dy.clamp(-600, 600) * .15, duration: time, curve: curve);
      await Future.wait([a.orCancel, b.orCancel]).catchError((Object _) => const <void>[]);
      if (!mounted) return;
    }
    _x.value = _y.value = 0;
    _flying = false;
    widget.onAct(way);
    if (mounted && !still(context)) unawaited(_enter.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final w = s.word;
    if (w == null) return const SizedBox();
    _shown = w.id;
    return Semantics(
      container: true,
      customSemanticsActions: {
        const CustomSemanticsAction(label: 'Biliyorum'): () => throwTo(Way.know),
        const CustomSemanticsAction(label: 'Bilmiyorum'): () => throwTo(Way.unknown),
        const CustomSemanticsAction(label: 'Favoriye ekle'): () => throwTo(Way.favourite),
        const CustomSemanticsAction(label: 'Çevir'): s.flip,
        const CustomSemanticsAction(label: 'Dinle'): () => s.store.speech.say(w.lemma),
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (_, e) {
          if (e is! KeyDownEvent) return KeyEventResult.ignored;
          final way = {LogicalKeyboardKey.arrowRight: Way.know, LogicalKeyboardKey.arrowLeft: Way.unknown, LogicalKeyboardKey.arrowUp: Way.favourite}[e.logicalKey];
          if (way != null) throwTo(way);
          if (e.logicalKey == LogicalKeyboardKey.space) s.flip();
          return way != null || e.logicalKey == LogicalKeyboardKey.space ? KeyEventResult.handled : KeyEventResult.ignored;
        },
        child: GestureDetector(
          excludeFromSemantics: true,
          onTap: s.flip,
          onPanUpdate: _update,
          onPanEnd: _end,
          onPanCancel: _return,
          child: AnimatedBuilder(
            animation: _move,
            builder: (_, child) => Transform.translate(
              offset: Offset(_x.value, _y.value),
              child: Transform.rotate(angle: _x.value / 1400, child: Transform.scale(scale: .95 + .05 * Curves.easeOutCubic.transform(_enter.value), child: child)),
            ),
            child: RepaintBoundary(
              child: Stack(fit: StackFit.expand, children: [
                FlipCard(key: ValueKey(w.id), word: w, flipped: s.flipped, onSay: () => s.store.speech.say(w.lemma)),
                IgnorePointer(child: AnimatedBuilder(animation: _move, builder: (context, _) => _Marks(_x.value, _y.value))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tick, cross or star that fades in while dragging.
class _Marks extends StatelessWidget {
  const _Marks(this.x, this.y);
  final double x, y;
  @override
  Widget build(BuildContext context) {
    Widget mark(Alignment at, double o, Color c, IconData i) => Align(
          alignment: at,
          child: o <= 0
              ? null
              : Padding(
                  padding: const EdgeInsets.all(30),
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(color: c.withValues(alpha: min(1, o)), shape: BoxShape.circle),
                    child: Icon(i, size: 38, color: Color.fromRGBO(255, 255, 255, min(1, o))),
                  ),
                ),
        );
    final up = y < 0 && y.abs() > x.abs();
    return Stack(children: [
      mark(Alignment.topLeft, up ? 0 : x / 90, Ice.button, CupertinoIcons.checkmark_alt),
      mark(Alignment.topRight, up ? 0 : -x / 90, Ice.danger, CupertinoIcons.xmark),
      mark(Alignment.bottomCenter, up ? -y / 120 : 0, const Color(0xFF9A6412), CupertinoIcons.star_fill),
    ]);
  }
}

class FlipCard extends StatefulWidget {
  const FlipCard({super.key, required this.word, required this.flipped, required this.onSay});
  final Word word;
  final bool flipped;
  final VoidCallback onSay;
  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: widget.flipped ? 1 : 0);

  @override
  void didUpdateWidget(FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flipped == widget.flipped) return;
    if (still(context)) {
      _c.value = widget.flipped ? 1 : 0;
    } else {
      widget.flipped ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final front = _Face(child: _Front(widget.word, widget.onSay)), back = _Face(child: WordBack(widget.word));
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = Curves.easeInOutCubic.transform(_c.value), showBack = t > .5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0007)
            ..rotateY((showBack ? t - 1 : t) * pi),
          child: showBack ? back : front,
        );
      },
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Frost(
        radius: 38,
        color: Color.alphaBlend(Ice.of(context).card, Ice.of(context).bg),
        child: LayoutBuilder(
          builder: (_, box) => SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(constraints: BoxConstraints(minHeight: box.maxHeight), child: Padding(padding: const EdgeInsets.all(26), child: child)),
          ),
        ),
      );
}

class _Front extends StatelessWidget {
  const _Front(this.word, this.onSay);
  final Word word;
  final VoidCallback onSay;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(word.pos, style: T.sub.on(ice.ink2)),
      const SizedBox(height: 8),
      FittedBox(fit: BoxFit.scaleDown, child: Text(word.lemma, locale: const Locale('en', 'GB'), style: T.large.on(ice.ink).copyWith(fontSize: 48, height: 1.1, letterSpacing: -1.6))),
      const SizedBox(height: 8),
      Text(word.ipa, semanticsLabel: '', style: T.body.on(ice.ink2).copyWith(fontSize: 20, letterSpacing: 0)),
      const SizedBox(height: 22),
      SayButton(onSay),
    ]);
  }
}

class SayButton extends StatelessWidget {
  const SayButton(this.onTap, {super.key});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        label: 'Telaffuzu dinle',
        radius: 28,
        child: Container(width: 56, height: 56, decoration: BoxDecoration(color: Ice.of(context).soft, shape: BoxShape.circle), child: Icon(CupertinoIcons.speaker_2_fill, size: 25, color: Ice.of(context).tint)),
      );
}

/// Meaning, example and related words. Also used on the word page.
class WordBack extends StatelessWidget {
  const WordBack(this.word, {super.key, this.showLemma = true});
  final Word word;
  final bool showLemma;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), en = const Locale('en', 'GB');
    Widget related(String label, List<String> words) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
            SizedBox(width: 84, child: Text(label, style: T.sub.on(ice.ink2))),
            Expanded(child: Text(words.join(', '), locale: en, style: T.sub.bold.on(ice.ink))),
          ]),
        );
    Widget line() => Container(height: .5, color: ice.line, margin: const EdgeInsets.symmetric(vertical: 20));
    return Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (showLemma) Text(word.lemma, locale: en, style: T.headline.on(ice.ink2)),
      const SizedBox(height: 4),
      Text(word.tr, style: T.large.on(ice.ink).copyWith(fontSize: 30, height: 1.18)),
      line(),
      Text(word.en, locale: en, style: T.body.on(ice.ink).copyWith(fontSize: 20, height: 1.35, fontWeight: FontWeight.w500)),
      const SizedBox(height: 6),
      Text(word.enTr, style: T.body.on(ice.ink2).copyWith(height: 1.35)),
      if (word.synonyms.isNotEmpty || word.antonyms.isNotEmpty) line(),
      if (word.synonyms.isNotEmpty) related('Eş anlamlı', word.synonyms),
      if (word.antonyms.isNotEmpty) related('Zıt anlamlı', word.antonyms),
    ]);
  }
}

// ---------- Quick check ----------

class QuickCheck extends StatefulWidget {
  const QuickCheck({super.key, required this.session});
  final Session session;
  @override
  State<QuickCheck> createState() => _QuickCheckState();
}

class _QuickCheckState extends State<QuickCheck> {
  Timer? _timer;
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pick(Word o) {
    final s = widget.session, right = o.id == s.word!.id;
    s.pick(o);
    buzz(s.store, strong: !right);
    if (right) _timer = Timer(const Duration(milliseconds: 750), s.closeCheck);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session, w = s.word!, ice = Ice.of(context), picked = s.picked, wrong = picked != null && picked.id != w.id;
    final white = const Color(0xFFFFFFFF);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still(context) ? 1 : 0, end: 1),
      duration: Duration(milliseconds: still(context) ? 0 : 350),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => ColoredBox(
        color: Color.fromRGBO(10, 25, 50, .3 * v),
        child: FractionalTranslation(translation: Offset(0, .25 * (1 - v)), child: child),
      ),
      child: Align(
        alignment: isWide(context) ? Alignment.center : Alignment.bottomCenter,
        child: SafeArea(
          minimum: const EdgeInsets.all(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: 'Hızlı kontrol',
              child: Glass(
                radius: BorderRadius.circular(38),
                color: ice.sheet,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Semantics(header: true, child: Text('${w.lemma} ne demek?', style: T.title.on(ice.ink))),
                    const SizedBox(height: 4),
                    Text(wrong ? 'Doğrusu: ${w.tr}. Bu kelime yarın yeniden gelecek.' : 'Bildiğini pekiştirmek için kısa bir kontrol.', style: T.sub.on(ice.ink2)),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: ColoredBox(
                        color: ice.fill,
                        child: Column(children: [
                          for (final (i, o) in s.options!.indexed)
                            () {
                              final ok = picked != null && o.id == w.id, bad = wrong && o.id == picked.id;
                              return Tap(
                                onTap: picked == null ? () => _pick(o) : null,
                                shrink: false,
                                radius: 0,
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 56),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: ok ? Ice.button : bad ? Ice.danger : null,
                                    border: i == s.options!.length - 1 ? null : Border(bottom: BorderSide(color: ice.line, width: .5)),
                                  ),
                                  child: Row(children: [
                                    Expanded(child: Text(o.tr, style: (ok || bad ? T.headline : T.body).on(ok || bad ? white : ice.ink))),
                                    if (ok || bad) Icon(ok ? CupertinoIcons.checkmark_alt : CupertinoIcons.xmark, size: 20, color: white, semanticLabel: ok ? 'doğru' : 'yanlış'),
                                  ]),
                                ),
                              );
                            }(),
                        ]),
                      ),
                    ),
                    if (wrong) ...[
                      const SizedBox(height: 16),
                      Text(w.en, locale: const Locale('en', 'GB'), style: T.body.on(ice.ink)),
                      const SizedBox(height: 2),
                      Text(w.enTr, style: T.sub.on(ice.ink2)),
                      const SizedBox(height: 16),
                      PrimaryButton('Devam Et', onTap: s.closeCheck),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- After the round ----------

class HistoryCard extends StatelessWidget {
  const HistoryCard(this.history, {super.key, this.limit});
  final List<Answer> history;
  final int? limit;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), all = history.reversed.toList(), rows = limit == null ? all : all.take(limit!).toList();
    final list = [
      for (final (i, a) in rows.indexed)
        ListRow(leading: Tick(a.known), title: a.word.lemma, english: true, titleBold: true, subtitle: a.word.tr, value: a.known ? null : 'Tekrar', minHeight: 56, last: i == rows.length - 1),
    ];
    return Frost(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 6), child: Text('Bu turda', style: T.headline.on(ice.ink))),
        if (rows.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 18), child: Text('Kaydırdığın kelimeler burada görünür.', style: T.sub.on(ice.ink2))),
        if (limit == null) Expanded(child: ListView(padding: EdgeInsets.zero, children: list)) else ...list,
      ]),
    );
  }
}

class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), complete = s.doneForToday, streak = s.currentStreak;
    final missed = session.history.where((a) => !a.known).length;
    final text = [
      if (complete && streak > 0) 'Serin $streak gün oldu.',
      if (missed > 0) 'Bilmediklerin yarın yeniden gelecek.' else 'Hepsini bildin.',
    ].join(' ');
    return ColoredBox(
      color: ice.bg,
      child: Stack(children: [
        const Positioned.fill(child: IceBackground()),
        Positioned.fill(
          child: Panes(
            nav: false,
            centered: true,
            left: [
              Center(
                child: SizedBox.square(
                  dimension: 190,
                  child: Ring(value: 1, size: 190, stroke: 21, child: FittedBox(child: ExcludeSemantics(child: _DrawnTick(ice.tint)))),
                ),
              ),
              Semantics(header: true, liveRegion: true, child: Text(complete ? 'Bugünlük tamam' : 'Tur bitti', textAlign: TextAlign.center, style: T.large.on(ice.ink))),
              Text(text, textAlign: TextAlign.center, style: T.body.on(ice.ink2)),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Metric('${session.xp}', 'XP')),
                Expanded(child: Metric('${session.known}', 'bilinen')),
                Expanded(child: Metric('${session.best}', 'en iyi kombo')),
              ]),
              if (s.syncError != null && s.cloud.signedIn) Text('Çevrimdışısın. XP bağlanınca eklenecek.', textAlign: TextAlign.center, style: T.note.on(ice.ink2)),
              if (s.reminder == null && s.rounds == 1) _AskReminder(),
            ],
            right: [
              if (isWide(context)) HistoryCard(session.history, limit: 6),
              PrimaryButton('Bitti', onTap: () {
                final nav = Navigator.of(context), offer = s.rounds == 3 && s.shop.available && !s.shop.premium;
                nav.pop();
                if (offer) openPaywall(nav.context); // Once, after the third round.
              }),
              LinkButton('Bir tur daha', onTap: () {
                Navigator.of(context).pop();
                openRound(context);
              }),
            ],
          ),
        ),
      ]),
    );
  }
}

/// Asked once, after the first round, when the user knows what the reminder is for.
class _AskReminder extends StatefulWidget {
  @override
  State<_AskReminder> createState() => _AskReminderState();
}

class _AskReminderState extends State<_AskReminder> {
  String? _note;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), s = Scope.read(context);
    return Frost(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(children: [
        Text(_note ?? 'Yarın 20.00\'de kısa bir hatırlatma ister misin? Günde en çok bir tane.', textAlign: TextAlign.center, style: T.sub.on(ice.ink)),
        if (_note == null)
          LinkButton('Hatırlat', onTap: () async {
            final ok = await s.setReminder(20 * 60);
            if (mounted) setState(() => _note = ok ? 'Tamam, yarın 20.00\'de.' : 'Bildirim izni kapalı. Ayarlardan açabilirsin.');
          }),
      ]),
    );
  }
}

class _DrawnTick extends StatelessWidget {
  const _DrawnTick(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: still(context) ? 1 : 0, end: 1),
        duration: Duration(milliseconds: still(context) ? 0 : 1300),
        curve: const Interval(.55, 1, curve: Curves.easeOutCubic),
        builder: (_, v, _) => CustomPaint(size: const Size(100, 100), painter: _TickPainter(v, color)),
      );
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.v, this.color);
  final double v;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (v <= 0) return;
    final path = Path()
      ..moveTo(16, 53)
      ..lineTo(40, 78)
      ..lineTo(86, 24);
    final m = path.computeMetrics().first;
    canvas.drawPath(
        m.extractPath(0, m.length * v),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_TickPainter o) => o.v != v || o.color != color;
}
