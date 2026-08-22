import 'dart:io';

import 'package:image/image.dart';

void main() {
  final outDir = Directory('../../artifacts/ui')..createSync(recursive: true);

  const screens = <String, String>{
    '01_onboarding': 'Onboarding',
    '02_home': 'Home',
    '03_signals': 'Signals',
    '04_signal_detail': 'Signal Detail',
    '05_performance': 'Performance',
    '06_watchlist': 'Watchlist',
    '07_settings': 'Settings',
    '08_home_offline': 'Home (Offline)',
    '09_home_error': 'Home (Error)',
  };

  for (final entry in screens.entries) {
    final image = Image(width: 390, height: 844);
    fill(image, color: ColorRgb8(18, 21, 28));

    // Header band
    fillRect(
      image,
      x1: 0,
      y1: 0,
      x2: 389,
      y2: 96,
      color: ColorRgb8(26, 31, 43),
    );

    drawString(
      image,
      'Crypto Signals - Impax24',
      font: arial14,
      x: 24,
      y: 28,
      color: ColorRgb8(243, 245, 250),
    );
    drawString(
      image,
      entry.value,
      font: arial24,
      x: 24,
      y: 140,
      color: ColorRgb8(47, 111, 237),
    );
    drawString(
      image,
      'Stage 1 fixture UI artifact',
      font: arial14,
      x: 24,
      y: 190,
      color: ColorRgb8(180, 189, 206),
    );
    drawString(
      image,
      'Replace with emulator screenshot before release review.',
      font: arial14,
      x: 24,
      y: 760,
      color: ColorRgb8(138, 148, 168),
    );

    File('${outDir.path}/${entry.key}.png')
        .writeAsBytesSync(encodePng(image));
  }

  stdout.writeln('Wrote ${screens.length} files to ${outDir.path}');
}
