<?php

namespace App\Filament\Resources\SignalResource\Pages;

use App\Domain\Shared\Enums\SignalStatus;
use App\Filament\Resources\SignalResource;
use Filament\Actions;
use Filament\Resources\Pages\EditRecord;

class EditSignal extends EditRecord
{
    protected static string $resource = SignalResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\DeleteAction::make()
                ->visible(fn () => $this->record->status === SignalStatus::Draft),
        ];
    }
}
