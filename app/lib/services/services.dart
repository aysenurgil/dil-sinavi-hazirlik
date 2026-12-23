/// What the app needs from the outside world. Tests replace these with fakes.
library;

import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../data/db.dart';
import '../data/words.dart';

abstract class Speech {
  Future<void> say(String english);
}

abstract class Reminders {
  Future<bool> askPermission();

  /// Replaces every pending reminder with [times].
  Future<void> schedule(List<DateTime> times);
}

/// The user's own files: hands a copy to the share sheet, reads one they choose.
abstract class Files {
  Future<void> share(String name, String text, Rect? from);

  /// Null when the user cancels.
  Future<String?> open();
}

typedef Offer = ({String id, String title, String price, String period});

/// Store purchases. [available] is false until store keys are configured.
abstract class Shop extends ChangeNotifier {
  bool get available;
  bool get premium;
  Future<List<Offer>> offers();

  /// Returns false when the user cancels.
  Future<bool> buy(String offerId, String? userId);
  Future<bool> restore(String? userId);
}

typedef LeagueRow = ({int place, String nickname, int xp, bool isMe, int tier});
typedef Profile = ({Exam exam, DateTime? examDate, int goal, bool inLeague});

/// Something the user can be told about, already in Turkish.
class AppError implements Exception {
  const AppError(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class Cloud extends ChangeNotifier {
  bool get available;

  /// Signed in with an e-mail address, not just an anonymous purchase id.
  bool get signedIn;
  String? get userId;
  String? get email;

  Future<void> sendCode(String email);
  Future<void> verify(String email, String code);

  /// An anonymous id, so that buying never requires an account.
  Future<String?> ensureUserId();
  Future<void> signOut();
  Future<void> deleteAccount();

  Future<void> sync(Db db, Profile profile, {required DateTime now});
  Future<List<LeagueRow>> league();
  Future<String?> nickname({bool roll = false});
  Future<List<Word>> downloadDeck(String deck);
  Future<void> reportWord(int wordId, String reason);
}
