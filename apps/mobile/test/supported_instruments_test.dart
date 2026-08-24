import 'package:crypto_signals/core/networking/api_client.dart';
import 'package:crypto_signals/data/db/app_database.dart';
import 'package:crypto_signals/data/repositories/api_signals_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'supported instruments use the last API catalogue while offline',
    () async {
      final database = AppDatabase.inMemory();
      addTearDown(database.close);
      final client = _SupportedInstrumentApiClient();
      final repository = ApiSignalsRepository(
        apiClient: client,
        database: database,
      );

      final live = await repository.fetchSupportedInstruments();
      expect(live, hasLength(1));
      expect(live.single.symbol, 'BTCUSDT');
      expect(live.single.pairLabel, 'BTC/USDT');

      client.offline = true;
      final cached = await repository.fetchSupportedInstruments();
      expect(cached, hasLength(1));
      expect(cached.single.symbol, 'BTCUSDT');
      expect(cached.single.marketType?.name, 'spot');
    },
  );
}

class _SupportedInstrumentApiClient extends ApiClient {
  bool offline = false;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    expect(path, '/markets/instruments');
    if (offline) {
      throw DioException(
        requestOptions: RequestOptions(path: path),
        type: DioExceptionType.connectionError,
      );
    }
    return {
      'data': [
        {
          'symbol': 'BTCUSDT',
          'exchange': 'Binance',
          'marketType': 'SPOT',
          'baseAsset': 'BTC',
          'quoteAsset': 'USDT',
        },
      ],
      'meta': {'serverTime': '2026-08-24T00:00:00Z'},
    };
  }
}
