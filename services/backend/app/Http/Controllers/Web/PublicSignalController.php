<?php

namespace App\Http\Controllers\Web;

use App\Domain\Shared\Enums\SignalStatus;
use App\Http\Controllers\Controller;
use App\Models\Signal;
use Illuminate\View\View;

class PublicSignalController extends Controller
{
    public function show(string $publicSlug): View
    {
        $signal = Signal::query()
            ->with(['instrument.exchange', 'targets', 'events'])
            ->where('public_slug', $publicSlug)
            ->whereNot('status', SignalStatus::Draft)
            ->firstOrFail();

        return view('public.signal', compact('signal'));
    }
}
