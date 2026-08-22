<?php

namespace App\Http\Resources;

use App\Models\Signal;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Signal */
class SignalSummaryResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $nearestTarget = $this->targets->sortBy('sequence')->first();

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
                'min' => number_format((float) $this->entry_min, 2, '.', ''),
                'max' => number_format((float) $this->entry_max, 2, '.', ''),
            ],
            'stopLoss' => number_format((float) $this->stop_loss, 2, '.', ''),
            'nearestTarget' => $nearestTarget ? number_format((float) $nearestTarget->price, 2, '.', '') : null,
            'riskLevel' => $this->risk_level->value,
            'timeframe' => $this->timeframe,
            'publishedAt' => $this->published_at?->utc()->toIso8601String(),
            'expiresAt' => $this->expires_at->utc()->toIso8601String(),
            'progressPercent' => $this->progressPercent(),
        ];
    }

    private function progressPercent(): float
    {
        return match ($this->status->value) {
            'TARGET_HIT' => 1.0,
            'STOP_HIT', 'EXPIRED', 'CANCELLED_BEFORE_ENTRY' => 0.0,
            'ENTRY_TRIGGERED' => 0.5,
            default => 0.1,
        };
    }
}
