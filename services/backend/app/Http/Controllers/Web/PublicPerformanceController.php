<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\PerformanceSnapshot;
use Illuminate\View\View;

class PublicPerformanceController extends Controller
{
    public function __invoke(): View
    {
        $snapshot = PerformanceSnapshot::query()
            ->where('range_key', '30d')
            ->where('market_type_filter', 'ALL')
            ->first();

        return view('public.performance', compact('snapshot'));
    }
}
