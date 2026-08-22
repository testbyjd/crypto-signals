<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Schedule::command('market:ingest-prices')->everyMinute();
Schedule::command('market:ingest-candles')->everyFiveMinutes();
Schedule::command('signals:evaluate')->everyMinute();
Schedule::command('performance:rebuild')->hourly();
Schedule::command('installations:prune-inactive')->daily();
