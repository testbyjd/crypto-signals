import 'package:crypto_signals/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('placeholder home renders bootstrap copy', (tester) async {
    await tester.pumpWidget(const CryptoSignalsApp());

    expect(find.text('Stage 0 bootstrap'), findsOneWidget);
    expect(find.textContaining('com.cryptosignals'), findsOneWidget);
  });
}
