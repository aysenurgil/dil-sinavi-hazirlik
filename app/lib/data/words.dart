import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../logic/rules.dart';

class Word {
  const Word(this.id, this.lemma, this.pos, this.ipa, this.tr, this.en, this.enTr, this.synonyms, this.antonyms);

  factory Word.fromList(List<dynamic> l) => Word(l[0] as int, l[1] as String, l[2] as String, l[3] as String, l[4] as String,
      l[5] as String, l[6] as String, (l[7] as List).cast<String>(), (l[8] as List).cast<String>());

  final int id;
  final String lemma, pos, ipa, tr, en, enTr;
  final List<String> synonyms, antonyms;

  List<dynamic> toList() => [id, lemma, pos, ipa, tr, en, enTr, synonyms, antonyms];
}

enum Exam {
  yds('yds', 'YDS', 'Genel akademik', ['akademik']),
  yokdilSaglik('yokdil_saglik', 'YÖKDİL Sağlık', 'Tıp, hemşirelik', ['saglik', 'akademik']),
  yokdilFen('yokdil_fen', 'YÖKDİL Fen', 'Fen, mühendislik', ['fen', 'akademik']),
  yokdilSosyal('yokdil_sosyal', 'YÖKDİL Sosyal', 'Sosyal bilimler', ['sosyal', 'akademik']),
  etep('etep', 'e-TEP', 'ÖSYM, dört beceri', ['akademik']),
  toefl('toefl', 'TOEFL iBT', '2026 formatı', ['akademik']),
  pte('pte', 'PTE Academic', 'Akademik İngilizce', ['akademik']),
  ielts('ielts', 'IELTS Academic', 'Yurt dışı başvuru', ['akademik']);

  const Exam(this.id, this.title, this.subtitle, this.decks);
  final String id, title, subtitle;
  final List<String> decks;

  static Exam byId(String? id) => values.firstWhere((e) => e.id == id, orElse: () => yds);
}

const premiumDecks = {'fen': 'Fen bilimleri', 'sosyal': 'Sosyal bilimler'};

/// All words this phone holds: the bundled free decks plus downloaded premium decks.
class WordBook {
  WordBook(this.words, this.decks);

  final Map<int, Word> words;
  final Map<String, List<int>> decks;

  static WordBook parse(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return WordBook(
      {for (final l in m['words'] as List) (l as List)[0] as int: Word.fromList(l)},
      {for (final e in (m['decks'] as Map<String, dynamic>).entries) e.key: (e.value as List).cast<int>()},
    );
  }

  static Future<WordBook> load() async => compute(parse, await rootBundle.loadString('assets/words.json', cache: false));

  /// Study order for an exam: field words and general words take turns.
  List<int> orderFor(Exam exam) => interleave([for (final d in exam.decks) decks[d] ?? const []]);

  void addDeck(String deck, List<Word> list) {
    decks[deck] = [for (final w in list) w.id];
    for (final w in list) {
      words[w.id] = w;
    }
  }

  void removeDeck(String deck) => decks.remove(deck);
}
