// Compatibility entry point for the Android brand asset generator.
// Run from apps/mobile: dart run tool/generate_brand_assets.dart
import 'dart:io';

void main() {
  final result = Process.runSync(
    'php',
    const ['tool/generate_android_brand_assets.php'],
    runInShell: false,
  );
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) {
    exitCode = result.exitCode;
  }
}
