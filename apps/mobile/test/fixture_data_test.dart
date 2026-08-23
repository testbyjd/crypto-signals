import 'package:crypto_signals/data/fixtures/fixture_data.dart';
import 'package:crypto_signals/data/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fixture detail map contains btc slug', () {
    final detail = fixtureSignalDetails['btc-usdt-long-01j8btc001'];
    expect(detail, isNotNull);
    expect(detail!.rationale, contains('Breakout retest'));
  });

  test('fixture OHLC range is complete and explicitly development data', () {
    final series = buildFixtureSignalCandles('btc-usdt-long-01j8btc001');

    expect(series.canRenderCandles, isTrue);
    expect(series.candles, isNotEmpty);
    expect(series.expectedCandleCount, series.candles.length);
    expect(series.developmentProvider, isTrue);
    expect(series.freshness, CandleFreshness.fresh);
    expect(series.marketSnapshot, isNotNull);
    expect(series.lastPrice, series.marketSnapshot!.price);
    expect(series.candles.last.close, series.marketSnapshot!.price);
    expect(series.reconciliationStatus, 'matched');
  });

  test('home, detail, watchlist, and latest candle share the ETH snapshot', () {
    final home = buildFixtureHome();
    final homeEth = home.tickers.firstWhere((ticker) => ticker.symbol == 'ETHUSDT');
    final detail = fixtureSignalDetails['eth-usdt-short-01j8eth002']!;
    final watchlistEth = fixtureWatchlist.firstWhere(
      (item) => item.symbol == 'ETHUSDT',
    );
    final candles = buildFixtureSignalCandles(detail.summary.slug);

    expect(homeEth.price, '3440.00');
    expect(detail.currentPrice, homeEth.price);
    expect(watchlistEth.price, homeEth.price);
    expect(candles.candles.last.close, homeEth.price);
    expect(home.marketData.developmentData, isTrue);
  });

  test('fixture performance exposes API-owned market segment thresholds', () {
    final performance = buildFixturePerformance();

    expect(performance.marketTypeSegments, hasLength(2));
    expect(
      performance.marketTypeSegments.every(
        (segment) => segment.minimumCompletedSetups == 5,
      ),
      isTrue,
    );
    expect(
      performance.marketTypeSegments.every(
        (segment) => segment.sufficientData ==
            (segment.completedCount >= segment.minimumCompletedSetups),
      ),
      isTrue,
    );
  });
}
