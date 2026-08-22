import 'package:crypto_signals/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('change formatting', () {
    // The API sends unsigned values like '1.25'. A leading-'+' check treated
    // every unsigned gain as a loss, so tickers rendered red on live data
    // while the '+1.82' fixtures stayed green.
    test('unsigned gain from the API is positive', () {
      expect(isPositiveChange('1.25'), isTrue);
      expect(signedChangeLabel('1.25'), '+1.25');
    });

    test('explicit signs are preserved', () {
      expect(isPositiveChange('+1.82'), isTrue);
      expect(isPositiveChange('-0.44'), isFalse);
      expect(signedChangeLabel('+1.82'), '+1.82');
      expect(signedChangeLabel('-0.44'), '-0.44');
    });

    test('zero is not shown as a loss', () {
      expect(isPositiveChange('0.00'), isTrue);
    });

    test('unparseable input does not crash', () {
      expect(isPositiveChange('n/a'), isFalse);
      expect(signedChangeLabel('n/a'), 'n/a');
    });
  });
}
