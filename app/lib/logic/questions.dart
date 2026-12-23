import 'dart:math';

import '../data/words.dart';

enum Ask { meaning, synonym, gap }

/// One question with three options, exactly one of them right.
class Question {
  const Question(this.word, this.ask, this.options, this.right, {this.before = '', this.after = ''});
  final Word word;
  final Ask ask;
  final List<String> options;
  final int right;

  /// For [Ask.gap]: the example sentence around the missing word.
  final String before, after;

  String get prompt => switch (ask) {
        Ask.meaning => '${word.lemma} ne demek?',
        Ask.synonym => '${word.lemma} ile yakın anlamlı olan hangisi?',
        Ask.gap => 'Boşluğa hangisi gelir?',
      };
}

typedef _Form = ({String text, String ending, int start, int end});

/// Builds questions from the word list alone. Wrong options are always the same part of speech
/// and never related to the right one or to each other.
class QuestionMaker {
  QuestionMaker(this._words, this._random);
  final Iterable<Word> Function() _words;
  final Random _random;
  final Map<int, _Form?> _forms = {};

  Question meaning(Word w) => _build(w, Ask.meaning, w.tr, _others(w), (o) => o.tr)!;

  Question? synonym(Word w) => w.synonyms.isEmpty ? null : _build(w, Ask.synonym, w.synonyms[_random.nextInt(w.synonyms.length)], _others(w), (o) => o.lemma);

  /// The example sentence without its word. The options come in the same form (-s, -ed, -ing)
  /// as they have in their own sentences, so grammar does not give the answer away.
  Question? gap(Word w) {
    final f = _form(w);
    if (f == null) return null;
    final before = w.en.substring(0, f.start), after = w.en.substring(f.end), article = RegExp(r'\ban? $', caseSensitive: false).hasMatch(before);
    final fit = _others(w).where((o) => _form(o)?.ending == f.ending && (!article || _vowel(o) == _vowel(w)));
    return _build(w, Ask.gap, f.text, fit, (o) => _form(o)!.text, before: before, after: after);
  }

  Iterable<Word> _others(Word w) => _words().where((o) => o.pos == w.pos && o.id != w.id).toList()..shuffle(_random);

  Question? _build(Word w, Ask ask, String right, Iterable<Word> others, String Function(Word) text, {String before = '', String after = ''}) {
    final used = [w], options = [right];
    for (final o in others) {
      if (options.length == 3) break;
      if (used.any((x) => related(o, x)) || options.contains(text(o))) continue;
      used.add(o);
      options.add(text(o));
    }
    if (options.length < 3) return null;
    options.shuffle(_random);
    return Question(w, ask, options, options.indexOf(right), before: before, after: after);
  }

  /// True when two words share a meaning or a synonym, so both could be a right answer.
  static bool related(Word a, Word b) {
    Set<String> parts(Word w) => {for (final m in w.tr.split(',')) m.trim()};
    Set<String> english(Word w) => {w.lemma.toLowerCase(), for (final s in w.synonyms) s.toLowerCase()};
    return parts(a).intersection(parts(b)).isNotEmpty || english(a).intersection(english(b)).isNotEmpty;
  }

  static bool _vowel(Word w) => RegExp('^[aeiouæɑɒʌəɜɪʊɔɛ]').hasMatch(w.ipa.replaceAll(RegExp('[ˈˌ/]'), ''));

  /// Where and in which form the word stands in its own example sentence.
  _Form? _form(Word w) => _forms.putIfAbsent(w.id, () {
        final lemma = w.lemma.toLowerCase(), sentence = w.en.toLowerCase();
        final stem = RegExp.escape(lemma.length > 4 ? lemma.replaceFirst(RegExp(r'[ey]$'), '') : lemma);
        final hits = RegExp('(?<![a-z-])$stem[a-z]*(?![a-z-])').allMatches(sentence).toList();
        // Twice in the sentence would give the answer away; at the start the capital letter would.
        if (hits.length != 1 || hits.first.start == 0) return null;
        final h = hits.first, text = h[0]!;
        final ending = text == lemma ? '' : const ['ing', 'ed', 's'].where(text.endsWith).firstOrNull;
        if (ending == null || text.length > lemma.length + 4) return null;
        return (text: text, ending: ending, start: h.start, end: h.end);
      });
}
