<?php

namespace App\Domain\Signals;

use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Signals\Exceptions\SignalValidationException;
use App\Models\Signal;
use App\Models\SignalTarget;

class SignalGeometryValidator
{
    /**
     * @param  array<int, array{sequence: int, price: string}>  $targets
     */
    public function validate(
        SignalDirection $direction,
        string $entryMin,
        string $entryMax,
        string $stopLoss,
        array $targets,
        ?\DateTimeInterface $expiresAt = null,
        ?\DateTimeInterface $publishedAt = null,
    ): void {
        $errors = [];

        if (bccomp($entryMin, $entryMax, 8) === 1) {
            $errors['entry_min'] = 'Entry minimum cannot exceed entry maximum.';
        }

        if ($targets === []) {
            $errors['targets'] = 'At least one target is required.';
        }

        $sequences = array_column($targets, 'sequence');
        if (count($sequences) !== count(array_unique($sequences))) {
            $errors['targets'] = 'Target sequences must be unique.';
        }

        foreach ($targets as $target) {
            $price = (string) $target['price'];

            if ($direction === SignalDirection::Long) {
                if (bccomp($price, $entryMax, 8) !== 1) {
                    $errors['targets'] = 'Long targets must be above the entry zone.';
                }
                if (bccomp($stopLoss, $entryMin, 8) !== -1) {
                    $errors['stop_loss'] = 'Long stop loss must be below the entry zone.';
                }
            } else {
                if (bccomp($price, $entryMin, 8) !== -1) {
                    $errors['targets'] = 'Short targets must be below the entry zone.';
                }
                if (bccomp($stopLoss, $entryMax, 8) !== 1) {
                    $errors['stop_loss'] = 'Short stop loss must be above the entry zone.';
                }
            }
        }

        if ($expiresAt !== null && $publishedAt !== null && $expiresAt <= $publishedAt) {
            $errors['expires_at'] = 'Expiry must be after publication time.';
        }

        if ($errors !== []) {
            throw new SignalValidationException('Signal validation failed.', $errors);
        }
    }

    public function validatePublishedSignal(Signal $signal): void
    {
        $signal->loadMissing('instrument');
        if ($signal->instrument?->market_type === null) {
            throw new SignalValidationException(
                'Signal validation failed.',
                ['instrument' => 'A classified market type is required for new publications.'],
            );
        }

        $targets = $signal->targets->map(fn (SignalTarget $target) => [
            'sequence' => $target->sequence,
            'price' => (string) $target->price,
        ])->all();

        $this->validate(
            $signal->direction,
            (string) $signal->entry_min,
            (string) $signal->entry_max,
            (string) $signal->stop_loss,
            $targets,
            $signal->expires_at,
            $signal->published_at ?? now(),
        );
    }
}
