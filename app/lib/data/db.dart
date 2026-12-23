import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:sqlite3/sqlite3.dart';

/// Everything the user has done, kept on the phone. All calls are synchronous:
/// the tables are small and each query is indexed, so a swipe never waits.
class Db {
  Db(this._db) {
    _db.execute('pragma journal_mode = wal; pragma synchronous = normal; pragma foreign_keys = on;');
    _migrate();
  }

  Db.open(String path) : this(sqlite3.open(path));
  Db.memory() : this(sqlite3.openInMemory());

  final Database _db;

  /// Grows with every write, so results worked out from the data can be kept until then.
  int revision = 0;

  void _write(String sql, [List<Object?> args = const []]) {
    revision++;
    _db.execute(sql, args);
  }

  void _migrate() {
    final version = _db.userVersion;
    if (version < 1) {
      _db.execute('''
        create table kv (k text primary key, v text not null) without rowid;
        create table cards (word_id integer primary key, due integer not null, stability real not null, difficulty real not null,
          state integer not null, reps integer not null, lapses integer not null, last_review integer not null,
          updated_at integer not null, dirty integer not null default 1);
        create index cards_due on cards (due);
        create table events (id text primary key, word_id integer not null, rating integer not null, kind text not null,
          at integer not null, day integer not null, xp integer not null, combo integer not null, synced integer not null default 0) without rowid;
        create index events_day on events (day, word_id);
        create index events_at on events (at);
        create index events_word on events (word_id, at);
        create index events_unsynced on events (synced) where synced = 0;
        create table favs (word_id integer primary key, on_ integer not null, dirty integer not null default 1);
        create table days (day integer primary key, words integer not null, xp integer not null, complete integer not null);
      ''');
      _db.userVersion = 1;
    }
  }

  void close() => _db.close();

  T transaction<T>(T Function() body) {
    _db.execute('begin immediate');
    try {
      final r = body();
      _db.execute('commit');
      return r;
    } catch (_) {
      _db.execute('rollback');
      rethrow;
    }
  }

  // ---------- Settings ----------
  Map<String, String> settings() => {for (final r in _db.select('select k, v from kv')) r['k'] as String: r['v'] as String};

  void set(String k, String? v) => v == null
      ? _write('delete from kv where k = ?', [k])
      : _write('insert into kv values (?, ?) on conflict (k) do update set v = excluded.v', [k, v]);

  // ---------- Cards ----------
  Map<int, CardRow> cards() => {for (final r in _db.select('select * from cards')) r['word_id'] as int: CardRow.fromRow(r)};

  void putCard(CardRow c, {bool dirty = true}) => _write('''
      insert into cards values (?,?,?,?,?,?,?,?,?,?) on conflict (word_id) do update set due = excluded.due, stability = excluded.stability,
        difficulty = excluded.difficulty, state = excluded.state, reps = excluded.reps, lapses = excluded.lapses,
        last_review = excluded.last_review, updated_at = excluded.updated_at, dirty = excluded.dirty''',
      [c.wordId, _ms(c.due), c.stability, c.difficulty, c.state, c.reps, c.lapses, _ms(c.lastReview), _ms(c.updatedAt), dirty ? 1 : 0]);

  void deleteCard(int wordId) => _write('delete from cards where word_id = ?', [wordId]);

  List<CardRow> dirtyCards(int limit) =>
      [for (final r in _db.select('select * from cards where dirty = 1 order by updated_at limit ?', [limit])) CardRow.fromRow(r)];

  /// Only clears cards that did not change while the upload was running.
  void cleanCards(List<CardRow> sent) {
    for (final c in sent) {
      _write('update cards set dirty = 0 where word_id = ? and updated_at = ?', [c.wordId, _ms(c.updatedAt)]);
    }
  }

  // ---------- Reviews ----------
  void addEvent(EventRow e) => _write('insert into events (id, word_id, rating, kind, at, day, xp, combo) values (?,?,?,?,?,?,?,?)',
      [e.id, e.wordId, e.rating, e.kind, _ms(e.at), e.day, e.xp, e.combo]);

  /// Returns false when the event has already reached the server.
  bool removeEvent(String id) {
    _write('delete from events where id = ? and synced = 0', [id]);
    return _db.updatedRows == 1;
  }

  EventRow? lastEvent() {
    final r = _db.select('select * from events order by at desc, id desc limit 1');
    return r.isEmpty ? null : EventRow.fromRow(r.first);
  }

  Set<int> wordsOn(int day) => {for (final r in _db.select('select distinct word_id from events where day = ?', [day])) r['word_id'] as int};

  int xpOn(int day) => _db.select('select coalesce(sum(xp), 0) x from events where day = ?', [day]).first['x'] as int;

  /// Words met for the very first time on [day].
  int newOn(int day) => _db.select('''select count(*) n from (select word_id from events where day = ? group by word_id) e
      where not exists (select 1 from events o where o.word_id = e.word_id and o.day < ?)
        and exists (select 1 from cards c where c.word_id = e.word_id and c.reps <= (select count(*) from events x where x.word_id = e.word_id))''',
      [day, day]).first['n'] as int;

  List<bool> lastChecks(int n) =>
      [for (final r in _db.select("select rating from events where kind = 'check' order by at desc limit ?", [n])) (r['rating'] as int) >= 3];

  /// Words missed at least three times since [since] and not yet answered right three times in a row.
  Map<int, int> misses(DateTime since) => {
        for (final r in _db.select('''select word_id, n from
            (select word_id, count(*) n, max(at) last from events where rating < 3 and at >= ? group by word_id having count(*) >= 3) m
          where (select count(*) from events k where k.word_id = m.word_id and k.at > m.last) < 3 order by n desc, word_id''', [_ms(since)]))
          r['word_id'] as int: r['n'] as int
      };

  int bestCombo() => _db.select('select coalesce(max(combo), 0) c from events').first['c'] as int;

  List<EventRow> unsynced(int limit, DateTime before) => [
        for (final r in _db.select('select * from events where synced = 0 and at <= ? order by at, id limit ?', [_ms(before), limit])) EventRow.fromRow(r)
      ];

  void markSynced(Iterable<String> ids) {
    for (final id in ids) {
      _write('update events set synced = 1 where id = ?', [id]);
    }
  }

  // ---------- Days ----------
  Map<int, DayRow> days() => {
        for (final r in _db.select('select * from days'))
          r['day'] as int: DayRow(r['words'] as int, r['xp'] as int, (r['complete'] as int) == 1)
      };

  void putDay(int day, DayRow d) => _write(
      'insert into days values (?,?,?,?) on conflict (day) do update set words = excluded.words, xp = excluded.xp, complete = excluded.complete',
      [day, d.words, d.xp, d.complete ? 1 : 0]);

  // ---------- Favourites ----------
  Set<int> favourites() => {for (final r in _db.select('select word_id from favs where on_ = 1')) r['word_id'] as int};

  void setFavourite(int wordId, bool on, {bool dirty = true}) => _write(
      'insert into favs values (?,?,?) on conflict (word_id) do update set on_ = excluded.on_, dirty = excluded.dirty', [wordId, on ? 1 : 0, dirty ? 1 : 0]);

  Map<int, bool> dirtyFavourites() => {for (final r in _db.select('select word_id, on_ from favs where dirty = 1')) r['word_id'] as int: r['on_'] == 1};

  void cleanFavourites(Map<int, bool> sent) {
    for (final e in sent.entries) {
      _write('update favs set dirty = 0 where word_id = ? and on_ = ?', [e.key, e.value ? 1 : 0]);
    }
  }

  // ---------- Account ----------
  /// The same progress belongs to a new account: send everything again.
  void markAllDirty() => _write('update cards set dirty = 1; update favs set dirty = 1; update events set synced = 0;');

  void eraseProgress() => _write('delete from cards; delete from events; delete from favs; delete from days;');

  /// Replaces all progress and the given settings in one step: either everything or nothing.
  void restore({required Map<String, String?> settings, required List<CardRow> cards, required List<EventRow> events, required Set<int> favourites, required Map<int, DayRow> days}) =>
      transaction(() {
        eraseProgress();
        settings.forEach(set);
        cards.forEach(putCard);
        events.forEach(addEvent);
        for (final id in favourites) {
          setFavourite(id, true);
        }
        days.forEach(putDay);
      });

  Map<String, Object?> export() => {
        'kv': [for (final r in _db.select("select * from kv where k not like 'deck%'")) Map.of(r)], // Deck texts are ours, not the user's.
        for (final t in ['cards', 'events', 'favs', 'days']) t: [for (final r in _db.select('select * from $t')) Map.of(r)],
      };
}

int _ms(DateTime t) => t.millisecondsSinceEpoch;
DateTime _utc(Object? ms) => DateTime.fromMillisecondsSinceEpoch(ms as int, isUtc: true);

class DayRow {
  const DayRow(this.words, this.xp, this.complete);
  final int words, xp;
  final bool complete;
}

class EventRow {
  const EventRow({required this.id, required this.wordId, required this.rating, required this.kind, required this.at, required this.day, required this.xp, required this.combo});

  factory EventRow.fromRow(Row r) => EventRow(id: r['id'] as String, wordId: r['word_id'] as int, rating: r['rating'] as int, kind: r['kind'] as String,
      at: _utc(r['at']), day: r['day'] as int, xp: r['xp'] as int, combo: r['combo'] as int);

  final String id, kind;
  final int wordId, rating, day, xp, combo;
  final DateTime at;

  Map<String, Object> toServer() => {'id': id, 'word_id': wordId, 'rating': rating, 'kind': kind, 'reviewed_at': at.toIso8601String()};
}

class CardRow {
  const CardRow({required this.wordId, required this.due, required this.stability, required this.difficulty, required this.state, required this.reps, required this.lapses, required this.lastReview, required this.updatedAt});

  factory CardRow.fromRow(Row r) => CardRow(wordId: r['word_id'] as int, due: _utc(r['due']), stability: r['stability'] as double, difficulty: r['difficulty'] as double,
      state: r['state'] as int, reps: r['reps'] as int, lapses: r['lapses'] as int, lastReview: _utc(r['last_review']), updatedAt: _utc(r['updated_at']));

  factory CardRow.fromServer(Map<String, dynamic> m) => CardRow(
      wordId: m['word_id'] as int,
      due: DateTime.parse(m['due'] as String).toUtc(),
      stability: (m['stability'] as num).toDouble(),
      difficulty: (m['difficulty'] as num).toDouble(),
      state: m['state'] as int,
      reps: m['reps'] as int,
      lapses: m['lapses'] as int,
      lastReview: DateTime.parse((m['last_review'] ?? m['updated_at']) as String).toUtc(),
      updatedAt: DateTime.parse(m['updated_at'] as String).toUtc());

  final int wordId, state, reps, lapses;
  final DateTime due, lastReview, updatedAt;
  final double stability, difficulty;

  bool get lasting => stability >= 21;

  fsrs.Card toFsrs() => fsrs.Card(cardId: wordId, state: fsrs.State.fromValue(state), stability: stability, difficulty: difficulty, due: due, lastReview: lastReview);

  Map<String, Object> toServer(String userId) => {
        'user_id': userId, 'word_id': wordId, 'due': due.toIso8601String(), 'stability': stability, 'difficulty': difficulty, 'state': state,
        'reps': reps, 'lapses': lapses, 'last_review': lastReview.toIso8601String(), 'updated_at': updatedAt.toIso8601String(),
      };
}
