import 'package:crypto_signals/core/providers/app_providers.dart';
import 'package:crypto_signals/core/theme/app_theme.dart';
import 'package:crypto_signals/core/widgets/common_widgets.dart';
import 'package:crypto_signals/features/signals/signal_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

void main() {
  testWidgets('signal detail renders fixture content', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'fixture_scenario': 'normal',
      'data_source_mode': 'fixture',
    });
    final prefs = await SharedPreferences.getInstance();

    // Render at a real phone size. The 800x600 default is not a device this
    // app targets, and the hero chart legitimately needs the taller viewport.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ...testProviderOverrides(),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const SignalDetailScreen(slug: 'btc-usdt-long-01j8btc001'),
        ),
      ),
    );
    await settleAsyncContent(tester);

    expect(find.byType(LoadingSkeleton), findsNothing);
    expect(find.text('Signal not found'), findsNothing);
    expect(find.text('BTC/USDT'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Rationale'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rationale'), findsOneWidget);
  });
}
