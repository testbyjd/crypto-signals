<?php

namespace App\Console\Commands;

use App\Domain\Market\MarketDataIngestionService;
use Illuminate\Console\Command;

class IngestMarketCandlesCommand extends Command
{
    protected $signature = 'market:ingest-candles {--interval=1h : Candle interval} {--days=7 : Lookback window in days}';

    protected $description = 'Ingest OHLCV candles for enabled instruments';

    public function handle(MarketDataIngestionService $ingestion): int
    {
        $interval = (string) $this->option('interval');
        $days = (int) $this->option('days');
        $from = now()->subDays($days);

        $result = $ingestion->ingestCandles($interval, $from, now());

        $this->info(sprintf(
            'Upserted %d candles across %d instruments (interval=%s).',
            $result['candles'],
            $result['instruments'],
            $interval,
        ));

        return self::SUCCESS;
    }
}
