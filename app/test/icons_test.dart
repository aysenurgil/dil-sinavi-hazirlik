@Tags(['shots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilsinavihazirlik/screens/onboarding.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Draws the store and launcher icons from [AppMarkPainter]: ICONS=1 tool/test.sh test/icons_test.dart
void main() {
  testWidgets('icons', skip: Platform.environment['ICONS'] == null, (t) => t.runAsync(() async {
    Future<void> draw(String path, int size, {bool square = true}) async {
      final rec = ui.PictureRecorder();
      AppMarkPainter(square: square).paint(Canvas(rec), Size.square(size.toDouble()));
      final img = await rec.endRecording().toImage(size, size);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      (File(path)..createSync(recursive: true)).writeAsBytesSync(png!.buffer.asUint8List());
    }

    await draw('ios/Runner/Assets.xcassets/AppIcon.appiconset/AppIcon.png', 1024);
    await draw('../store/play-icon-512.png', 512);
    for (final (d, s) in const [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]) {
      await draw('android/app/src/main/res/mipmap-$d/ic_launcher.png', s, square: false);
    }
  }));
}
