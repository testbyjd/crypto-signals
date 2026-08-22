<?php

namespace App\Filament\Resources;

use App\Domain\Shared\Enums\MarketType;
use App\Filament\Resources\InstrumentResource\Pages;
use App\Models\Instrument;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;

class InstrumentResource extends Resource
{
    protected static ?string $model = Instrument::class;

    protected static ?string $navigationIcon = 'heroicon-o-currency-dollar';

    protected static ?string $navigationGroup = 'Market';

    public static function form(Form $form): Form
    {
        return $form->schema([
            Forms\Components\Select::make('exchange_id')->relationship('exchange', 'name')->required(),
            Forms\Components\TextInput::make('symbol')->required(),
            Forms\Components\TextInput::make('base_asset')->required(),
            Forms\Components\TextInput::make('quote_asset')->required(),
            Forms\Components\Select::make('market_type')
                ->options(collect(MarketType::cases())->mapWithKeys(fn ($c) => [$c->value => $c->value]))
                ->required(),
            Forms\Components\TextInput::make('price_scale')->numeric()->default(2),
            Forms\Components\TextInput::make('quantity_scale')->numeric()->default(4),
            Forms\Components\Toggle::make('enabled')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table->columns([
            Tables\Columns\TextColumn::make('symbol'),
            Tables\Columns\TextColumn::make('exchange.name'),
            Tables\Columns\TextColumn::make('market_type'),
            Tables\Columns\IconColumn::make('enabled')->boolean(),
        ])->actions([
            Tables\Actions\EditAction::make(),
        ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ManageInstruments::route('/'),
        ];
    }
}
