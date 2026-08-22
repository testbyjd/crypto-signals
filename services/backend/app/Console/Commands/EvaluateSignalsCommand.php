<?php

namespace App\Console\Commands;

use App\Domain\Performance\SignalRecalculationService;
use Illuminate\Console\Command;

class EvaluateSignalsCommand extends Command
{
    protected $signature = 'signals:evaluate';

    protected $description = 'Evaluate active published signals against stored market candles';

    public function handle(SignalRecalculationService $recalculation): int
    {
        $result = $recalculation->evaluateAllActive();

        $this->info(sprintf('Evaluated %d active signals.', $result['evaluated']));

        return self::SUCCESS;
    }
}
