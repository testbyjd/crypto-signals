<?php

namespace App\Domain\Signals;

use App\Models\Signal;
use Illuminate\Support\Str;

class SignalSlugGenerator
{
    public function generate(Signal $signal): string
    {
        $signal->loadMissing('instrument');

        $symbol = Str::lower($signal->instrument->symbol);
        $direction = Str::lower($signal->direction->value);

        return "{$symbol}-{$direction}-".Str::lower((string) $signal->id);
    }
}
