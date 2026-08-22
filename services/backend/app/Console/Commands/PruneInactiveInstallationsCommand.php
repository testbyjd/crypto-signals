<?php

namespace App\Console\Commands;

use App\Models\Installation;
use Illuminate\Console\Command;

class PruneInactiveInstallationsCommand extends Command
{
    protected $signature = 'installations:prune-inactive
                            {--days= : Override INSTALLATION_INACTIVITY_DAYS}
                            {--dry-run : Report how many rows would be deleted}';

    protected $description = 'Delete installation records inactive beyond the configured retention window';

    public function handle(): int
    {
        $days = (int) ($this->option('days') ?: config('legal.installation_inactivity_days', 90));
        if ($days < 1) {
            $this->error('Retention days must be >= 1.');

            return self::FAILURE;
        }

        $cutoff = now()->subDays($days);
        $query = Installation::query()
            ->where(function ($builder) use ($cutoff): void {
                $builder->where('last_seen_at', '<', $cutoff)
                    ->orWhere(function ($inner) use ($cutoff): void {
                        $inner->whereNull('last_seen_at')
                            ->where('updated_at', '<', $cutoff);
                    });
            });

        $count = (clone $query)->count();
        if ($this->option('dry-run')) {
            $this->info("Would delete {$count} installation(s) inactive since {$cutoff->toIso8601String()}.");

            return self::SUCCESS;
        }

        $deleted = $query->delete();
        $this->info("Deleted {$deleted} installation(s) inactive since {$cutoff->toIso8601String()}.");

        return self::SUCCESS;
    }
}
