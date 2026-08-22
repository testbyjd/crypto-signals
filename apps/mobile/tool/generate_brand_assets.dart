// Generates branded launcher/splash placeholder PNGs for the recovery release.
// Run: dart run tool/generate_brand_assets.dart
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

void main() {
  final root = Directory.current.path;
  final resDir = Directory(p.join(root, 'android/app/src/main/res'));
  final storeDir = Directory(p.join(root, 'store_assets'));
  storeDir.createSync(recursive: true);

  final densities = <String, int>{
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };

  for (final entry in densities.entries) {
    final dir = Directory(p.join(resDir.path, entry.key));
    dir.createSync(recursive: true);
    final icon = _brandIcon(entry.value);
    File(p.join(dir.path, 'ic_launcher.png')).writeAsBytesSync(img.encodePng(icon));
  }

  final splash = _splash(512);
  File(p.join(resDir.path, 'drawable', 'splash_logo.png'))
      .writeAsBytesSync(img.encodePng(splash));
  File(p.join(storeDir.path, 'feature_graphic_placeholder.png'))
      .writeAsBytesSync(img.encodePng(_featureGraphic()));
  File(p.join(storeDir.path, 'icon_512_placeholder.png'))
      .writeAsBytesSync(img.encodePng(_brandIcon(512)));
  File(p.join(storeDir.path, 'README.md')).writeAsStringSync('''
# Store asset placeholders

These are temporary brand placeholders for Play Console until the owner supplies final artwork.

Replace before submission:

- `icon_512_placeholder.png` → Play high-res icon (512x512)
- `feature_graphic_placeholder.png` → Play feature graphic (1024x500)
- screenshots from a real device/emulator (see `artifacts/ui/` capture flow)

Do not invent partnership logos or guaranteed-profit claims in final artwork.
''');

  stdout.writeln('Generated launcher icons, splash logo, and store placeholders.');
}

img.Image _brandIcon(int size) {
  final image = img.Image(width: size, height: size);
  img.fill(image, color: img.ColorRgba8(11, 15, 23, 255));
  final margin = (size * 0.12).round();
  img.fillRect(
    image,
    x1: margin,
    y1: margin,
    x2: size - margin,
    y2: size - margin,
    color: img.ColorRgba8(20, 32, 48, 255),
  );
  final accent = img.ColorRgba8(56, 189, 248, 255);
  final cx = size ~/ 2;
  final cy = size ~/ 2;
  final radius = (size * 0.22).round();
  img.fillCircle(image, x: cx, y: cy, radius: radius, color: accent);
  img.drawLine(
    image,
    x1: (size * 0.28).round(),
    y1: (size * 0.68).round(),
    x2: (size * 0.72).round(),
    y2: (size * 0.32).round(),
    color: img.ColorRgba8(226, 232, 240, 255),
    thickness: (size * 0.06).clamp(2, 16).toInt(),
  );
  return image;
}

img.Image _splash(int size) {
  final image = img.Image(width: size, height: size);
  img.fill(image, color: img.ColorRgba8(11, 15, 23, 255));
  final icon = _brandIcon((size * 0.42).round());
  img.compositeImage(
    image,
    icon,
    dstX: (size - icon.width) ~/ 2,
    dstY: (size - icon.height) ~/ 2,
  );
  return image;
}

img.Image _featureGraphic() {
  final image = img.Image(width: 1024, height: 500);
  img.fill(image, color: img.ColorRgba8(11, 15, 23, 255));
  img.fillRect(
    image,
    x1: 0,
    y1: 0,
    x2: 1024,
    y2: 8,
    color: img.ColorRgba8(56, 189, 248, 255),
  );
  final icon = _brandIcon(220);
  img.compositeImage(image, icon, dstX: 72, dstY: 140);
  return image;
}
