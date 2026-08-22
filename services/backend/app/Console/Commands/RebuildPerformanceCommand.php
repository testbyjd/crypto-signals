<?php

namespace App\Console\Commands;

use App\Domain\Performance\PerformanceAggregator;
use Illuminate\Console\Command;

class RebuildPerformanceCommand extends Command
{
    protected $signature = 'performance:rebuild';

    protected $description = 'Rebuild performance aggregate snapshots for all configured ranges';

    public function handle(PerformanceAggregator $aggregator): int
    {
        $snapshots = $aggregator->rebuildAll();

        $this->info(sprintf('Rebuilt %d performance snapshots.', count($snapshots)));

        return self::SUCCESS;
    }
}
