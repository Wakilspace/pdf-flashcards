// Draws the app's logo, the same sparkles mark as the header, at every size
// that is needed. To change the logo, edit this file and run:
//
//   flutter test tool/make_icons.dart
//   dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_flashcards/theme.dart';

/// [mark] is the width of the sparkles and [radius] the roundness of the
/// corners, both as a share of [size].
Future<void> draw(
  String path,
  int size, {
  double mark = 0.56,
  double radius = 0,
  bool background = true,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final area = Offset.zero & Size.square(size.toDouble());
  if (background) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(area, Radius.circular(size * radius)),
      Paint()..color = AppColors.ink,
    );
  }
  const icon = LucideIcons.sparkles;
  final text = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: size * mark,
        height: 1,
        color: Colors.white,
      ),
    ),
  )..layout();
  text.paint(canvas, area.center - text.size.center(Offset.zero));
  final image = await recorder.endRecording().toImage(size, size);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  testWidgets('draws the icons', (tester) async {
    await tester.runAsync(() async {
      const package = 'packages/lucide_icons_flutter';
      await (FontLoader(
        '$package/${LucideIcons.sparkles.fontFamily}',
      )..addFont(rootBundle.load('$package/assets/lucide.ttf'))).load();

      // Sources for flutter_launcher_icons (Android and iOS). Android may crop
      // the foreground to its middle two thirds, so its mark is smaller.
      await draw('assets/icon/icon.png', 1024);
      await draw(
        'assets/icon/foreground.png',
        1024,
        mark: 0.38,
        background: false,
      );

      await draw('web/favicon.png', 48, mark: 0.66, radius: 0.24);
      await draw('web/icons/apple-touch-icon.png', 180);
      for (final size in [192, 512]) {
        await draw('web/icons/Icon-$size.png', size, radius: 0.22);
        await draw('web/icons/Icon-maskable-$size.png', size, mark: 0.46);
      }
    });
  });
}
