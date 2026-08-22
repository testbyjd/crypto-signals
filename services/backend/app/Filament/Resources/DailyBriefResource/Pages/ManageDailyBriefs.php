<?php

namespace App\Filament\Resources\DailyBriefResource\Pages;

use App\Filament\Resources\DailyBriefResource;
use Filament\Actions;
use Filament\Resources\Pages\ManageRecords;

class ManageDailyBriefs extends ManageRecords
{
    protected static string $resource = DailyBriefResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Actions\CreateAction::make(),
        ];
    }

    protected function mutateFormDataBeforeCreate(array $data): array
    {
        $data['created_by'] = auth()->id();

        return $data;
    }
}
