import 'dart:convert';

import 'db.dart';
import 'words.dart';

/// A copy of the user's progress as a file. Reading is strict: the file may have been edited or
/// belong to another app, so every value is checked before anything on the phone changes.
class Backup {
  Backup._(this.settings, this.cards, this.events, this.favourites, this.days);

  static const app = 'dil-sinavi-hazirlik', version = 1;

  /// The settings that move with the user. The reminder stays out: its permission belongs to the phone.
  static final Map<String, bool Function(String)> _allowed = {
    'exam': (v) => Exam.values.any((e) => e.id == v),
    'exam_date': (v) => DateTime.tryParse(v) != null,
    'goal': (v) => const {'10', '20', '30', '50'}.contains(v),
    'haptics': _flag,
    'rounds': (v) => (int.tryParse(v) ?? -1) >= 0,
    'name': (v) => v.trim().isNotEmpty && v.length <= 40,
    'avatar': (v) => (int.tryParse(v) ?? -1) >= 0,
    'later': (v) => _json(v) is List && (_json(v) as List).every((x) => x is int),
    'perfect': _flag,
  };
  static Iterable<String> get settingKeys => _allowed.keys;

  final Map<String, String> settings;
  final List<CardRow> cards;
  final List<EventRow> events;
  final Set<int> favourites;
  final Map<int, DayRow> days;

  int get xp => days.values.fold(0, (n, d) => n + d.xp);

  static String write(Db db) => const JsonEncoder.withIndent(' ').convert({'app': app, 'version': version, ...db.export()});

  /// Throws [FormatException] when anything is not as [write] made it.
  static Backup read(String text) {
    final root = _json(text);
    if (root is! Map || root['app'] != app || root['version'] != version) throw const FormatException('not a backup');
    final settings = <String, String>{};
    for (final r in _rows(root, 'kv')) {
      final k = r['k'], v = r['v'];
      if (k is! String || v is! String) throw const FormatException('setting');
      final check = _allowed[k];
      if (check == null) continue;
      if (!check(v)) throw FormatException('setting $k');
      settings[k] = v;
    }
    final ids = {for (final r in _rows(root, 'events')) r['id']};
    if (ids.length != _rows(root, 'events').length) throw const FormatException('events');
    return Backup._(
      settings,
      [
        for (final r in _rows(root, 'cards'))
          CardRow(
              wordId: _int(r, 'word_id', 1), due: _time(r, 'due'), stability: _real(r, 'stability', .001, 40000), difficulty: _real(r, 'difficulty', 1, 10),
              state: _int(r, 'state', 1, 3), reps: _int(r, 'reps', 0), lapses: _int(r, 'lapses', 0), lastReview: _time(r, 'last_review'), updatedAt: _time(r, 'updated_at')),
      ],
      [
        for (final r in _rows(root, 'events'))
          EventRow(
              id: _text(r, 'id', RegExp(r'^[0-9a-f-]{36}$')), wordId: _int(r, 'word_id', 1), rating: _int(r, 'rating', 1, 4), kind: _text(r, 'kind', RegExp(r'^(swipe|check)$')),
              at: _time(r, 'at'), day: _int(r, 'day', 0, 100000), xp: _int(r, 'xp', 0, 50), combo: _int(r, 'combo', 0)),
      ],
      {for (final r in _rows(root, 'favs')) if (_int(r, 'on_', 0, 1) == 1) _int(r, 'word_id', 1)},
      {for (final r in _rows(root, 'days')) _int(r, 'day', 0, 100000): DayRow(_int(r, 'words', 0), _int(r, 'xp', 0), _int(r, 'complete', 0, 1) == 1)},
    );
  }

  static bool _flag(String v) => v == '0' || v == '1';

  static Object? _json(String s) {
    try {
      return jsonDecode(s);
    } on FormatException {
      return null;
    }
  }

  static List<Map<String, dynamic>> _rows(Map<dynamic, dynamic> root, String table) {
    final list = root[table];
    if (list is! List || list.any((r) => r is! Map<String, dynamic>)) throw FormatException(table);
    return list.cast<Map<String, dynamic>>();
  }

  static int _int(Map<String, dynamic> r, String k, int min, [int max = 0xFFFFFFFF]) {
    final v = r[k];
    if (v is! int || v < min || v > max) throw FormatException(k);
    return v;
  }

  static double _real(Map<String, dynamic> r, String k, double min, double max) {
    final v = r[k];
    if (v is! num || !(v >= min && v <= max)) throw FormatException(k);
    return v.toDouble();
  }

  static String _text(Map<String, dynamic> r, String k, RegExp shape) {
    final v = r[k];
    if (v is! String || !shape.hasMatch(v)) throw FormatException(k);
    return v;
  }

  /// Between 2020 and 2200: the longest interval is a hundred years.
  static DateTime _time(Map<String, dynamic> r, String k) => DateTime.fromMillisecondsSinceEpoch(_int(r, k, 1577836800000, 7258118400000), isUtc: true);
}
