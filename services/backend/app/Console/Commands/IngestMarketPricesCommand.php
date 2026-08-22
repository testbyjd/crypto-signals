<?php

namespace App\Console\Commands;

use App\Domain\Market\MarketDataIngestionService;
use Illuminate\Console\Command;

class IngestMarketPricesCommand extends Command
{
    protected $signature = 'market:ingest-prices';

    protected $description = 'Refresh cached market price snapshots for enabled instruments';

    public function handle(MarketDataIngestionService $ingestion): int
    {
        $result = $ingestion->ingestPrices();

        $this->info(sprintf(
            'Refreshed %d snapshots across %d instruments.',
            $result['snapshots'],
            $result['instruments'],
        ));

        return self::SUCCESS;
    }
}
