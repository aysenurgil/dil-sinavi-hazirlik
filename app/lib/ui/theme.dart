import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Colours from design/build.py. One tint, frosted neutrals, light and dark.
class Ice {
  const Ice({required this.dark, required this.bg, required this.facets, required this.ink, required this.ink2, required this.ink3, required this.tint, required this.no,
      required this.mid, required this.low, required this.mat, required this.card, required this.glass, required this.sheet, required this.soft, required this.fill,
      required this.line, required this.lens, required this.edge, required this.shadow});

  final bool dark;
  final Color bg, ink, ink2, ink3, tint, no, mid, low, mat, card, glass, sheet, soft, fill, line, lens, edge, shadow;
  final List<Color> facets;

  /// Filled buttons keep the same blue in both modes; white text on it is 4.6:1.
  static const button = Color(0xFF1E6EF4);
  static const danger = Color(0xFFC2410C);

  static const light = Ice(
    dark: false,
    bg: Color(0xFFE9F0F7),
    facets: [Color(0xFFFBFDFF), Color(0xFFD9E8F6), Color(0xFFE8EDF8), Color(0xFFC6DDF3)],
    ink: Color(0xFF0B1524), ink2: Color(0xFF4E5C6C), ink3: Color(0xFFA3B0BF),
    tint: Color(0xFF1E6EF4), no: Color(0xFFC2410C), mid: Color(0xFF94C0F5), low: Color(0xFFCBDDF0),
    mat: Color(0x9EFFFFFF), card: Color(0xB3FFFFFF), glass: Color(0x80FFFFFF), sheet: Color(0xF0F6FAFE),
    soft: Color(0x1C1E6EF4), fill: Color(0x26506E96), line: Color(0x38324B6E), lens: Color(0x295A78A0),
    edge: Color(0xF2FFFFFF), shadow: Color(0x21284B7D),
  );

  static const night = Ice(
    dark: true,
    bg: Color(0xFF0A111C),
    facets: [Color(0xFF0E1826), Color(0xFF16273D), Color(0xFF111C2E), Color(0xFF1C3450)],
    ink: Color(0xFFF3F7FC), ink2: Color(0xFFA9B7C8), ink3: Color(0xFF5F6E80),
    tint: Color(0xFF5CB8FF), no: Color(0xFFFF8A5C), mid: Color(0xFF2F6DA8), low: Color(0xFF2A3E55),
    mat: Color(0x21789BC8), card: Color(0x2B82A5D2), glass: Color(0x2B8CAAD2), sheet: Color(0xF51C2A3E),
    soft: Color(0x295CB8FF), fill: Color(0x2E96B4D7), line: Color(0x33AAC3E1), lens: Color(0x33A0BEE1),
    edge: Color(0x38FFFFFF), shadow: Color(0x59000000),
  );

  static Ice of(BuildContext c) => MediaQuery.platformBrightnessOf(c) == Brightness.dark ? night : light;
}

/// Apple's text ladder; sizes grow with the system text setting.
abstract final class T {
  static TextStyle _s(double size, double height, FontWeight w, [double tracking = -.02]) =>
      TextStyle(fontSize: size, height: height / size, fontWeight: w, letterSpacing: size * tracking);
  static final large = _s(34, 41, FontWeight.w700);
  static final title = _s(22, 28, FontWeight.w700);
  static final headline = _s(17, 22, FontWeight.w600);
  static final body = _s(17, 22, FontWeight.w400);
  static final sub = _s(15, 20, FontWeight.w400, -.015);
  static final note = _s(13, 18, FontWeight.w400, -.005);
  static final number = _s(28, 34, FontWeight.w700, -.03);
}

extension Style on TextStyle {
  TextStyle on(Color c) => copyWith(color: c);
  TextStyle get bold => copyWith(fontWeight: FontWeight.w600);
}

bool get isApple => defaultTargetPlatform == TargetPlatform.iOS;

/// True when the user asked the system for less motion.
bool still(BuildContext c) => MediaQuery.disableAnimationsOf(c) || View.of(c).platformDispatcher.accessibilityFeatures.reduceMotion;

bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= 840;

const _months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
const _days = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const shortDays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const dayInitials = ['P', 'S', 'Ç', 'P', 'C', 'C', 'P'];

String longDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String dayDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${_days[d.weekday - 1]}';
String clock(int minutes) => '${(minutes ~/ 60).toString().padLeft(2, '0')}.${(minutes % 60).toString().padLeft(2, '0')}';

/// An estimate, so it does not pretend to be exact: 377 becomes 380.
String roughly(int n) => thousands(n < 10 ? n : (n / 10).round() * 10);

/// 1250 becomes 1.250.
String thousands(int n) => n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
