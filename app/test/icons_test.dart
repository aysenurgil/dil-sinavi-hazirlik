@Tags(['shots'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dilsinavihazirlik/screens/onboarding.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A PNG without an alpha channel: App Store rejects icons that have one, and Play rejects such feature graphics.
Future<List<int>> opaquePng(ui.Image img) async {
  final rgba = (await img.toByteData())!.buffer.asUint8List();
  final w = img.width, h = img.height, rows = Uint8List(h * (1 + w * 3));
  for (var y = 0, o = 0; y < h; y++) {
    rows[o++] = 0;
    for (var x = 0; x < w; x++, o += 3) {
      final i = (y * w + x) * 4;
      if (rgba[i + 3] != 255) throw StateError('see-through pixel at $x,$y');
      rows.setRange(o, o + 3, rgba, i);
    }
  }
  List<int> u32(int v) => (ByteData(4)..setUint32(0, v)).buffer.asUint8List();
  List<int> chunk(String type, List<int> data) {
    final body = [...ascii.encode(type), ...data];
    var crc = 0xFFFFFFFF;
    for (final b in body) {
      crc ^= b;
      for (var k = 0; k < 8; k++) {
        crc = crc & 1 == 1 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
      }
    }
    return [...u32(data.length), ...body, ...u32(crc ^ 0xFFFFFFFF)];
  }

  return [
    ...const [137, 80, 78, 71, 13, 10, 26, 10],
    ...chunk('IHDR', [...u32(w), ...u32(h), 8, 2, 0, 0, 0]),
    ...chunk('IDAT', ZLibCodec(level: 9).encode(rows)),
    ...chunk('IEND', const []),
  ];
}

/// Draws the store and launcher icons from [AppMarkPainter]: ICONS=1 tool/test.sh test/icons_test.dart
void main() {
  testWidgets('icons', skip: Platform.environment['ICONS'] == null, (t) => t.runAsync(() async {
    Future<void> draw(String path, int size, {bool square = true}) async {
      final rec = ui.PictureRecorder();
      AppMarkPainter(square: square).paint(Canvas(rec), Size.square(size.toDouble()));
      final img = await rec.endRecording().toImage(size, size);
      final png = square ? await opaquePng(img) : (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      (File(path)..createSync(recursive: true)).writeAsBytesSync(png);
    }

    await draw('ios/Runner/Assets.xcassets/AppIcon.appiconset/AppIcon.png', 1024);
    await draw('../store/play-icon-512.png', 512);
    for (final (d, s) in const [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]) {
      await draw('android/app/src/main/res/mipmap-$d/ic_launcher.png', s, square: false);
    }

    // Play feature graphic: the mark on the same ice, without text so it needs no translation.
    final rec = ui.PictureRecorder(), canvas = Canvas(rec);
    const area = Rect.fromLTWH(0, 0, 1024, 500);
    canvas.drawRect(area, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF7FBFF), Color(0xFFA9CDF2)]).createShader(area));
    canvas.translate(332, 65);
    const AppMarkPainter(symbolOnly: true).paint(canvas, const Size.square(360));
    File('../store/play-feature-1024x500.png').writeAsBytesSync(await opaquePng(await rec.endRecording().toImage(1024, 500)));
  }));
}
