import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoSearchTextField;
import 'package:flutter/widgets.dart';

import '../data/words.dart';
import '../logic/rules.dart';
import '../logic/store.dart';
import '../services/services.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'exam.dart';
import 'open.dart';
import 'round.dart';

class WordsPage extends StatefulWidget {
  const WordsPage({super.key, required this.filter});
  final WordFilter filter;
  @override
  State<WordsPage> createState() => _WordsPageState();
}

class _WordsPageState extends State<WordsPage> {
  late WordFilter _filter = widget.filter;
  String _query = '';

  List<Word> _find(Store s) {
    final weak = _filter == WordFilter.weak ? s.weak : const <int, int>{}, q = _fold(_query.trim());
    bool fits(int id) => switch (_filter) {
          WordFilter.all => true,
          WordFilter.weak => weak.containsKey(id),
          WordFilter.favourites => s.favourites.contains(id),
          WordFilter.fresh => !s.cards.containsKey(id),
          WordFilter.lasting => s.cards[id]?.lasting ?? false,
          WordFilter.growing => s.cards[id]?.lasting == false,
        };
    final list = [
      for (final id in _filter == WordFilter.weak || _filter == WordFilter.favourites ? s.book.words.keys : s.order)
        if (fits(id) && (q.isEmpty || _fold(s.book.words[id]!.lemma).contains(q) || _fold(s.book.words[id]!.tr).contains(q))) s.book.words[id]!
    ];
    return _filter == WordFilter.weak ? (list..sort((a, b) => weak[b.id]!.compareTo(weak[a.id]!))) : list
      ..sort((a, b) => _filter == WordFilter.fresh || _filter == WordFilter.weak ? 0 : a.lemma.compareTo(b.lemma));
  }

  static String _fold(String s) => s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().replaceAll('ı', 'i');

  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), safe = MediaQuery.paddingOf(context), words = _find(s);
    final locked = _filter == WordFilter.weak && !s.unlimited;
    return ColoredBox(
      color: ice.bg,
      child: Stack(children: [
        const Positioned.fill(child: IceBackground()),
        Sides(child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(children: [
              Expanded(
                child: CustomScrollView(slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, safe.top + 10, 20, 14),
                    sliver: SliverToBoxAdapter(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: [
                        Align(alignment: Alignment.centerLeft, child: RoundGlass(icon: CupertinoIcons.chevron_back, label: 'Geri', onTap: () => Navigator.of(context).maybePop())),
                        Semantics(header: true, child: Text('Kelimelerim', style: T.large.on(ice.ink))),
                        CupertinoSearchTextField(
                          placeholder: 'İngilizce veya Türkçe ara',
                          style: T.body.on(ice.ink),
                          placeholderStyle: T.body.on(ice.ink2),
                          itemColor: ice.ink2,
                          backgroundColor: ice.fill,
                          borderRadius: BorderRadius.circular(22),
                          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                          autocorrect: false,
                          onChanged: (q) => setState(() => _query = q),
                        ),
                        SizedBox(
                          height: MediaQuery.textScalerOf(context).scale(15) + 29,
                          child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [
                            for (final f in WordFilter.values)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Tap(
                                  onTap: () => setState(() => _filter = f),
                                  selected: f == _filter,
                                  radius: 22,
                                  child: Container(
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    decoration: BoxDecoration(color: f == _filter ? Ice.button : ice.fill, borderRadius: BorderRadius.circular(22)),
                                    child: Text(f.label, style: T.sub.bold.on(f == _filter ? const Color(0xFFFFFFFF) : ice.ink)),
                                  ),
                                ),
                              ),
                          ]),
                        ),
                        Text(words.isEmpty ? _empty() : '${thousands(words.length)} kelime', style: T.sub.on(ice.ink2)),
                      ]),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, safe.bottom + 24),
                    sliver: DecoratedSliver(
                      decoration: BoxDecoration(color: ice.mat, borderRadius: BorderRadius.circular(26), border: words.isEmpty ? null : Border.all(color: ice.edge, width: .75)),
                      sliver: SliverList.builder(
                        itemCount: words.length,
                        itemBuilder: (c, i) => ListRow(
                          title: words[i].lemma,
                          english: true,
                          titleBold: true,
                          subtitle: words[i].tr,
                          last: i == words.length - 1,
                          trailing: s.favourites.contains(words[i].id) ? const Icon(CupertinoIcons.star_fill, size: 17, color: Color(0xFFB7791F), semanticLabel: 'favori') : null,
                          onTap: () => openWord(c, words[i].id),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              if (_filter == WordFilter.weak && words.isNotEmpty && _query.isEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, safe.bottom + 16),
                  child: PrimaryButton(locked ? 'Premium ile Çalış' : 'Bunları Çalış', onTap: () => locked ? openPaywall(context) : openRound(context, only: [for (final w in words.take(20)) w.id])),
                ),
            ]),
          ),
        )),
      ]),
    );
  }

  String _empty() => _query.isNotEmpty
      ? 'Sonuç yok. Yazımı veya filtreyi değiştir.'
      : switch (_filter) {
          WordFilter.weak => 'Şu an seni zorlayan kelime yok. Bir kelimeyi üç kez bilemezsen buraya gelir.',
          WordFilter.favourites => 'Favorin yok. Kartı yukarı kaydırarak ekleyebilirsin.',
          WordFilter.lasting => 'Henüz kalıcı kelime yok. Üç haftadan uzun hatırladığın kelimeler buraya gelir.',
          WordFilter.growing => 'Pekişen kelime yok. Bir tur çalışınca burası dolar.',
          _ => 'Burada kelime yok.',
        };
}

class WordPage extends StatelessWidget {
  const WordPage(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), w = s.book.words[id]!, card = s.cards[id], fav = s.favourites.contains(id), ice = Ice.of(context);
    final days = card == null ? null : dayOf(card.due) - s.today;
    return SubPage(title: w.lemma, children: [
      Row(spacing: 16, children: [
        SayButton(() => s.speech.say(w.lemma)),
        Expanded(child: Text('${w.pos}\n${w.ipa}', style: T.body.on(ice.ink2))),
        RoundGlass(icon: fav ? CupertinoIcons.star_fill : CupertinoIcons.star, label: fav ? 'Favorilerden çıkar' : 'Favorilere ekle', onTap: () => s.toggleFavourite(id)),
      ]),
      Frost(padding: const EdgeInsets.all(20), child: WordBack(w, showLemma: false)),
      Frost(
        child: Column(children: [
          ListRow(title: 'Örneği dinle', leading: const IconTile(CupertinoIcons.speaker_2_fill, Ice.button), chevron: false, onTap: () => s.speech.say(w.en)),
          ListRow(
            last: !s.cloud.available,
            title: 'Sonraki tekrar',
            leading: const IconTile(CupertinoIcons.arrow_2_circlepath, Color(0xFFC96A00)),
            value: days == null ? 'Yeni kelime' : days <= 0 ? 'Bugün' : days == 1 ? 'Yarın' : '$days gün sonra',
          ),
          if (s.cloud.available) ListRow(title: 'Hata bildir', leading: const IconTile(CupertinoIcons.flag_fill, Color(0xFF5B6B80)), last: true, onTap: () => _report(context, s, w)),
        ]),
      ),
    ]);
  }

  Future<void> _report(BuildContext context, Store s, Word w) async {
    const reasons = {'meaning': 'Anlam yanlış', 'sentence': 'Örnek cümle hatalı', 'pronunciation': 'Telaffuz yanlış', 'other': 'Başka bir sorun'};
    final reason = await sheet<String>(
      context,
      title: 'Sorun ne?',
      child: (c) => ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ColoredBox(
          color: Ice.of(c).fill,
          child: Column(children: [for (final e in reasons.entries) ListRow(title: e.value, last: e.key == 'other', chevron: false, onTap: () => Navigator.of(c).pop(e.key))]),
        ),
      ),
    );
    if (reason == null || !context.mounted) return;
    String message;
    try {
      if (s.cloud.userId == null) throw const AppError('Hata bildirmek için giriş yap. Böylece aynı bildirimi iki kez almayız.');
      await s.cloud.reportWord(w.id, reason);
      message = 'Teşekkürler. İnceleyip düzelteceğiz.';
    } on AppError catch (e) {
      message = e.message;
    }
    if (context.mounted) await note(context, message);
  }
}

/// A short message with a single button.
Future<void> note(BuildContext context, String message, {String title = 'Bilgi'}) => sheet<void>(
      context,
      title: title,
      child: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 18, children: [Text(message, style: T.body.on(Ice.of(c).ink2)), PrimaryButton('Tamam', onTap: () => Navigator.of(c).pop())]),
    );
