<?php

namespace App\Http\Resources;

use App\Domain\Market\Contracts\CanonicalMarketSnapshot;
use App\Models\Signal;
use App\Models\SignalEvent;
use App\Models\SignalTarget;
use App\Support\FinancialDisclaimer;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Signal */
class SignalDetailResource extends JsonResource
{
    public function __construct(
        Signal $resource,
        private readonly CanonicalMarketSnapshot $marketSnapshot,
    ) {
        parent::__construct($resource);
    }

    public function toArray(Request $request): array
    {
        return [
            'id' => (string) $this->id,
            'slug' => $this->public_slug,
            'instrument' => [
                'symbol' => $this->instrument->symbol,
                'exchange' => $this->instrument->exchange->name,
                'marketType' => $this->instrument->market_type?->value,
            ],
            'direction' => $this->direction->value,
            'status' => $this->status->value,
            'entryZone' => [
                'min' => $this->formatDecimal($this->entry_min),
                'max' => $this->formatDecimal($this->entry_max),
            ],
            'stopLoss' => $this->formatDecimal($this->stop_loss),
            'nearestTarget' => $this->targets->sortBy('sequence')->first()
                ? $this->formatDecimal($this->targets->sortBy('sequence')->first()->price)
                : null,
            'progressPercent' => match ($this->status->value) {
                'TARGET_HIT', 'WON', 'TARGET_PARTIAL' => 1.0,
                'STOP_HIT', 'LOST', 'EXPIRED', 'EXPIRED_NOT_TRIGGERED', 'CANCELLED_BEFORE_ENTRY', 'AMBIGUOUS' => 0.0,
                'ENTRY_TRIGGERED' => 0.5,
                default => 0.1,
            },
            'targets' => $this->targets->map(fn (SignalTarget $target) => [
                'sequence' => $target->sequence,
                'price' => $this->formatDecimal($target->price),
                'hitAt' => $target->hit_at?->utc()->toIso8601String(),
            ])->values(),
            'riskLevel' => $this->risk_level->value,
            'timeframe' => $this->timeframe,
            'publishedAt' => $this->published_at?->utc()->toIso8601String(),
            'expiresAt' => $this->expires_at->utc()->toIso8601String(),
            'currentPrice' => $this->marketSnapshot->price,
            'priceUpdatedAt' => $this->marketSnapshot->asOf->toIso8601String(),
            'marketSnapshot' => $this->marketSnapshot->toArray(),
            'rationale' => $this->rationale,
            'events' => $this->events->map(fn (SignalEvent $event) => [
                'id' => (string) $event->id,
                'type' => $event->type->value,
                'occurredAt' => $event->occurred_at->utc()->toIso8601String(),
                'source' => $event->source->value,
                'marketPrice' => $event->market_price !== null ? $this->formatDecimal($event->market_price) : null,
                'reason' => $event->reason,
            ])->values(),
            'methodologyVersion' => $this->methodology_version,
            'financialDisclaimer' => FinancialDisclaimer::TEXT,
        ];
    }

    private function formatDecimal(mixed $value): string
    {
        return number_format((float) $value, 2, '.', '');
    }
}
