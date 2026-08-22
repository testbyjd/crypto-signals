import 'package:crypto_signals/data/fixtures/fixture_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fixture detail map contains btc slug', () {
    final detail = fixtureSignalDetails['btc-usdt-long-01j8btc001'];
    expect(detail, isNotNull);
    expect(detail!.rationale, contains('Breakout retest'));
  });
}
