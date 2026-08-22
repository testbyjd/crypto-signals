<?php

namespace App\Filament\Resources;

use App\Domain\Shared\Enums\MarketState;
use App\Filament\Resources\DailyBriefResource\Pages;
use App\Models\DailyBrief;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class DailyBriefResource extends Resource
{
    protected static ?string $model = DailyBrief::class;

    protected static ?string $navigationIcon = 'heroicon-o-newspaper';

    protected static ?string $navigationGroup = 'Content';

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\DatePicker::make('brief_date')->required(),
            Forms\Components\Select::make('market_state')
                ->options(collect(MarketState::cases())->mapWithKeys(fn ($c) => [$c->value => $c->value]))
                ->required(),
            Forms\Components\TextInput::make('title')->required(),
            Forms\Components\Textarea::make('summary')->required()->rows(5),
            Forms\Components\DateTimePicker::make('published_at'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table->columns([
            Tables\Columns\TextColumn::make('brief_date')->date(),
            Tables\Columns\TextColumn::make('market_state'),
            Tables\Columns\TextColumn::make('title')->limit(40),
            Tables\Columns\TextColumn::make('published_at')->dateTime(),
        ])->actions([
            Tables\Actions\EditAction::make(),
        ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ManageDailyBriefs::route('/'),
        ];
    }
}
