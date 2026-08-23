<?php

namespace App\Http\Resources;

use App\Domain\Market\Contracts\CanonicalMarketSnapshot;
use App\Models\MarketSnapshot;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin MarketSnapshot */
class TickerResource extends JsonResource
{
    public function __construct(
        MarketSnapshot $resource,
        private readonly CanonicalMarketSnapshot $canonicalSnapshot,
    ) {
        parent::__construct($resource);
    }

    public function toArray(Request $request): array
    {
        return [
            'symbol' => $this->canonicalSnapshot->symbol,
            'exchange' => $this->canonicalSnapshot->exchange,
            'lastPrice' => $this->canonicalSnapshot->price,
            'changePercent24h' => $this->change_percent_24h !== null
                ? bcadd((string) $this->change_percent_24h, '0', 2)
                : null,
            'high24h' => $this->high_24h !== null
                ? bcadd((string) $this->high_24h, '0', (int) $this->instrument->price_scale)
                : null,
            'low24h' => $this->low_24h !== null
                ? bcadd((string) $this->low_24h, '0', (int) $this->instrument->price_scale)
                : null,
            'volume24h' => $this->volume_24h !== null
                ? bcadd((string) $this->volume_24h, '0', 8)
                : null,
            'cachedAt' => $this->canonicalSnapshot->asOf->toIso8601String(),
            'provider' => $this->canonicalSnapshot->provider,
            'marketSnapshot' => $this->canonicalSnapshot->toArray(),
        ];
    }
}
