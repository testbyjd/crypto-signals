<?php

namespace App\Http\Resources;

use App\Models\MarketSnapshot;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin MarketSnapshot */
class TickerResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'symbol' => $this->instrument->symbol,
            'lastPrice' => number_format((float) $this->last_price, 2, '.', ''),
            'changePercent24h' => $this->change_percent_24h !== null
                ? number_format((float) $this->change_percent_24h, 2, '.', '')
                : null,
            'high24h' => $this->high_24h !== null ? number_format((float) $this->high_24h, 2, '.', '') : null,
            'low24h' => $this->low_24h !== null ? number_format((float) $this->low_24h, 2, '.', '') : null,
            'volume24h' => $this->volume_24h !== null
                ? number_format((float) $this->volume_24h, 8, '.', '')
                : null,
            'cachedAt' => $this->cached_at->utc()->toIso8601String(),
            'provider' => $this->provider,
        ];
    }
}
