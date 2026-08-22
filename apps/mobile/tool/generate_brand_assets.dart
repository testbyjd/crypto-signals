// Generates Android and small-size assets from the transparent Impax24 mark.
// The source PNG is rasterized from brand/source_logo.ai by the companion
// extraction tool; this script only creates density variants.
// Run from apps/mobile: dart run tool/generate_brand_assets.dart
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

void main() {
  final root = Directory.current.path;
  final sourceFile = File(p.join(root, 'assets/brand/impax24_mark.png'));
  final source = img.decodePng(sourceFile.readAsBytesSync());
  if (source == null || source.numChannels < 4) {
    throw StateError('Expected a transparent vector-derived Impax24 PNG.');
  }

  final resDir = Directory(p.join(root, 'android/app/src/main/res'));
  final storeDir = Directory(p.join(root, 'store_assets'))..createSync(recursive: true);
  final densities = <String, int>{
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };

  for (final entry in densities.entries) {
    final dir = Directory(p.join(resDir.path, entry.key))..createSync(recursive: true);
    _writePng(p.join(dir.path, 'ic_launcher.png'), _launcher(source, entry.value));
  }

  _writePng(
    p.join(root, 'assets/brand/impax24_mark_small.png'),
    img.copyResize(source, width: 64, height: 64, interpolation: img.Interpolation.average),
  );
  _writePng(
    p.join(resDir.path, 'drawable', 'splash_logo.png'),
    _transparentMark(source, canvasSize: 220, markSize: 142),
  );
  _writePng(p.join(storeDir.path, 'icon_512.png'), _launcher(source, 512));

  stdout.writeln('Generated Impax24 launcher, splash, store, and small-size assets.');
}

img.Image _launcher(img.Image source, int size) {
  final output = img.Image(width: size, height: size, numChannels: 4);
  img.fill(output, color: img.ColorRgba8(7, 11, 18, 255));
  img.fillCircle(
    output,
    x: size ~/ 2,
    y: size ~/ 2,
    radius: (size * 0.38).round(),
    color: img.ColorRgba8(20, 41, 52, 255),
  );

  final mark = img.copyResize(
    source,
    width: (size * 0.72).round(),
    height: (size * 0.72).round(),
    interpolation: img.Interpolation.average,
  );
  img.compositeImage(
    output,
    mark,
    dstX: (size - mark.width) ~/ 2,
    dstY: (size - mark.height) ~/ 2,
  );
  return output;
}

img.Image _transparentMark(
  img.Image source, {
  required int canvasSize,
  required int markSize,
}) {
  final output = img.Image(width: canvasSize, height: canvasSize, numChannels: 4);
  img.fill(output, color: img.ColorRgba8(0, 0, 0, 0));
  final mark = img.copyResize(
    source,
    width: markSize,
    height: markSize,
    interpolation: img.Interpolation.average,
  );
  img.compositeImage(
    output,
    mark,
    dstX: (canvasSize - markSize) ~/ 2,
    dstY: (canvasSize - markSize) ~/ 2,
  );
  return output;
}

void _writePng(String path, img.Image image) {
  File(path).writeAsBytesSync(img.encodePng(image, level: 9));
}
