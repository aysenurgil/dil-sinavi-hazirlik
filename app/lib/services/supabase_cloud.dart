import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/db.dart';
import '../data/words.dart';
import '../logic/rules.dart';
import 'config.dart';
import 'services.dart';

/// Keeps the session in the Keychain / Keystore instead of plain preferences.
class _SecureSession extends LocalStorage {
  const _SecureSession();
  static const _key = 'session';
  static const _box = FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device));

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<String?> accessToken() async {
    try {
      return await _box.read(key: _key);
    } catch (_) {
      return null; // Unreadable after a device restore: the user signs in again.
    }
  }

  @override
  Future<void> removePersistedSession() => _box.delete(key: _key);
  @override
  Future<void> persistSession(String persistSessionString) => _box.write(key: _key, value: persistSessionString);
}

class SupabaseCloud extends Cloud {
  SupabaseCloud._(this._client) {
    _sub = _client?.auth.onAuthStateChange.listen((s) {
      if (s.event != AuthChangeEvent.tokenRefreshed) notifyListeners();
    }, onError: (Object _) {});
  }

  static Future<SupabaseCloud> start() async {
    if (Config.supabaseUrl.isEmpty || Config.supabaseKey.isEmpty) return SupabaseCloud._(null);
    try {
      final s = await Supabase.initialize(
        url: Config.supabaseUrl,
        publishableKey: Config.supabaseKey,
        authOptions: const FlutterAuthClientOptions(localStorage: _SecureSession(), detectSessionInUri: false),
        debug: false,
      );
      return SupabaseCloud._(s.client);
    } catch (e) {
      debugPrint('cloud unavailable: $e');
      return SupabaseCloud._(null);
    }
  }

  final SupabaseClient? _client;
  StreamSubscription<AuthState>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  SupabaseClient get _c => _client ?? (throw const AppError('Hesap özelliği şu an kapalı.'));
  User? get _user => _client?.auth.currentUser;

  @override
  bool get available => _client != null;
  @override
  bool get signedIn => _user != null && !(_user!.isAnonymous);
  @override
  String? get userId => _user?.id;
  @override
  String? get email => _user?.email;

  /// Turns every failure into one sentence the user can act on. Nothing personal is logged.
  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body().timeout(const Duration(seconds: 25));
    } on AppError {
      rethrow;
    } on AuthException catch (e) {
      throw AppError(switch (e.code) {
        'otp_expired' => 'Kod yanlış veya süresi dolmuş. Yeni kod iste.',
        'over_email_send_rate_limit' || 'over_request_rate_limit' => 'Çok fazla deneme oldu. Biraz bekleyip tekrar dene.',
        'validation_failed' || 'email_address_invalid' => 'E-posta adresini kontrol et.',
        _ => 'Giriş yapılamadı. Biraz sonra tekrar dene.',
      });
    } on SocketException {
      throw const AppError('İnternet bağlantısı yok.');
    } on TimeoutException {
      throw const AppError('Bağlantı çok yavaş. Biraz sonra tekrar dene.');
    } catch (e) {
      debugPrint('cloud call failed: ${e.runtimeType}');
      throw const AppError('Sunucuya ulaşılamadı. Biraz sonra tekrar dene.');
    }
  }

  @override
  Future<void> sendCode(String email) => _guard(() => _c.auth.signInWithOtp(email: email.trim()));

  @override
  Future<void> verify(String email, String code) => _guard(() => _c.auth.verifyOTP(email: email.trim(), token: code.trim(), type: OtpType.email));

  @override
  Future<String?> ensureUserId() => _guard(() async {
        if (_user == null) await _c.auth.signInAnonymously();
        return _user?.id;
      });

  @override
  Future<void> signOut() => _guard(() => _c.auth.signOut(scope: SignOutScope.local));

  @override
  Future<void> deleteAccount() => _guard(() async {
        await _c.rpc<void>('delete_account');
        try {
          await _c.auth.signOut(scope: SignOutScope.local);
        } catch (_) {} // The session is already invalid on the server.
      });

  // ---------- Sync ----------
  static const _batch = 200;

  @override
  Future<void> sync(Db db, Profile profile, {required DateTime now}) => _guard(() async {
        final uid = userId!, settings = db.settings(), first = settings['account'] != uid;
        if (first) {
          db.markAllDirty();
          db.set('pulled_at', null);
          db.set('account', uid);
        }
        await _c.from('profiles').upsert({
          'user_id': uid,
          'exam': profile.exam.id,
          'exam_date': profile.examDate?.toIso8601String().substring(0, 10),
          'daily_goal': profile.goal,
          'in_league': profile.inLeague,
        });

        while (true) {
          final rows = db.unsynced(_batch, now);
          if (rows.isEmpty) break;
          final recent = [for (final e in rows) if (now.difference(e.at).inDays < 30) e.toServer()];
          if (recent.isNotEmpty) await _c.rpc<int>('submit_reviews', params: {'events': recent});
          db.markSynced(rows.map((e) => e.id));
        }
        while (true) {
          final rows = db.dirtyCards(_batch);
          if (rows.isEmpty) break;
          await _c.from('card_states').upsert([for (final r in rows) r.toServer(uid)]);
          db.cleanCards(rows);
        }
        final favs = db.dirtyFavourites();
        if (favs.isNotEmpty) {
          final on = [for (final e in favs.entries) if (e.value) {'user_id': uid, 'word_id': e.key}];
          final off = [for (final e in favs.entries) if (!e.value) e.key];
          if (on.isNotEmpty) await _c.from('favorites').upsert(on, ignoreDuplicates: true);
          if (off.isNotEmpty) await _c.from('favorites').delete().eq('user_id', uid).inFilter('word_id', off);
          db.cleanFavourites(favs);
        }

        await _pull(db, uid, first ? null : settings['pulled_at'], profile.goal, first: first);
      });

  Future<void> _pull(Db db, String uid, String? since, int goal, {required bool first}) async {
    var newest = since ?? '1970-01-01T00:00:00Z';
    for (var page = 0;; page++) {
      final rows = await _c.from('card_states').select().eq('user_id', uid).gt('updated_at', since ?? '1970-01-01T00:00:00Z').order('updated_at').order('word_id').range(page * 500, page * 500 + 499);
      final local = db.cards();
      db.transaction(() {
        for (final m in rows) {
          final c = CardRow.fromServer(m), mine = local[c.wordId];
          if (mine == null || c.updatedAt.isAfter(mine.updatedAt)) db.putCard(c, dirty: false);
        }
      });
      if (rows.isNotEmpty) newest = rows.last['updated_at'] as String;
      if (rows.length < 500) break;
    }
    if (first) {
      for (final m in await _c.from('favorites').select('word_id').eq('user_id', uid)) {
        db.setFavourite(m['word_id'] as int, true, dirty: false);
      }
      final local = db.days();
      for (final m in (await _c.rpc<List<dynamic>>('my_days')).cast<Map<String, dynamic>>()) {
        final day = dayOf(DateTime.parse(m['day'] as String)), words = m['words'] as int, mine = local[day];
        if (mine == null || mine.words < words) db.putDay(day, DayRow(words, m['xp'] as int, (mine?.complete ?? false) || words >= goal));
      }
    }
    db.set('pulled_at', newest);
  }

  // ---------- League ----------
  @override
  Future<List<LeagueRow>> league() => _guard(() async => [
        for (final m in (await _c.rpc<List<dynamic>>('league_table')).cast<Map<String, dynamic>>())
          (place: m['place'] as int, nickname: m['nickname'] as String, xp: m['xp'] as int, isMe: m['is_me'] as bool, tier: m['tier'] as int)
      ]);

  @override
  Future<String?> nickname({bool roll = false}) => _guard(() async {
        if (roll) return _c.rpc<String?>('roll_nickname');
        return (await _c.from('profiles').select('nickname').eq('user_id', userId!).maybeSingle())?['nickname'] as String?;
      });

  // ---------- Words ----------
  @override
  Future<List<Word>> downloadDeck(String deck) => _guard(() async {
        final out = <Word>[];
        for (var from = 0;; from += 500) {
          final rows = await _c
              .from('deck_words')
              .select('rank, words!inner(id, lemma, pos, ipa, meaning_tr, example_en, example_tr, synonyms, antonyms)')
              .eq('deck_id', deck)
              .order('rank')
              .range(from, from + 499);
          for (final r in rows) {
            final w = r['words'] as Map<String, dynamic>;
            out.add(Word(w['id'] as int, w['lemma'] as String, w['pos'] as String, (w['ipa'] ?? '') as String, w['meaning_tr'] as String, w['example_en'] as String,
                w['example_tr'] as String, (w['synonyms'] as List).cast<String>(), (w['antonyms'] as List).cast<String>()));
          }
          if (rows.length < 500) return out;
        }
      });

  @override
  Future<void> reportWord(int wordId, String reason) =>
      _guard(() => _c.from('word_reports').insert({'word_id': wordId, 'reason': reason}).catchError((Object e) {
            if (e is PostgrestException && e.code == '23505') return; // Already reported.
            throw e;
          }));
}
