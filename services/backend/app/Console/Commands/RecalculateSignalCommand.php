<?php

namespace App\Console\Commands;

use App\Domain\Performance\SignalRecalculationService;
use App\Models\Signal;
use Illuminate\Console\Command;

class RecalculateSignalCommand extends Command
{
    protected $signature = 'signals:recalculate {signal : Signal ULID or public slug}';

    protected $description = 'Recalculate lifecycle and performance for one published signal';

    public function handle(SignalRecalculationService $recalculation): int
    {
        $key = (string) $this->argument('signal');

        $signal = Signal::query()
            ->where('id', $key)
            ->orWhere('public_slug', $key)
            ->first();

        if ($signal === null) {
            $this->error('Signal not found.');

            return self::FAILURE;
        }

        $recalculation->recalculate($signal);

        $this->info(sprintf('Recalculated signal %s (%s).', $signal->id, $signal->status->value));

        return self::SUCCESS;
    }
}
