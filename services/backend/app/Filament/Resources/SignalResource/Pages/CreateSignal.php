<?php

namespace App\Filament\Resources\SignalResource\Pages;

use App\Domain\Shared\Enums\SignalStatus;
use App\Filament\Resources\SignalResource;
use Filament\Resources\Pages\CreateRecord;

class CreateSignal extends CreateRecord
{
    protected static string $resource = SignalResource::class;

    protected function mutateFormDataBeforeCreate(array $data): array
    {
        $data['created_by'] = auth()->id();
        $data['status'] = SignalStatus::Draft;

        return $data;
    }
}
