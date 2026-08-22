<?php

namespace App\Filament\Resources;

use App\Domain\Market\CandleInterval;
use App\Domain\Performance\SignalRecalculationService;
use App\Domain\Shared\Enums\RiskLevel;
use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\ManualOutcomeOverrideService;
use App\Domain\Signals\SignalCorrectionService;
use App\Domain\Signals\SignalPublishService;
use App\Filament\Resources\SignalResource\Pages;
use App\Models\Signal;
use Filament\Forms;
use Filament\Forms\Form;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Tables;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class SignalResource extends Resource
{
    protected static ?string $model = Signal::class;

    protected static ?string $navigationIcon = 'heroicon-o-bolt';

    protected static ?string $navigationGroup = 'Signals';

    protected static ?int $navigationSort = 1;

    public static function form(Form $form): Form
    {
        return $form
            ->schema([
                Forms\Components\Select::make('instrument_id')
                    ->relationship('instrument', 'symbol', fn (Builder $query) => $query->with('exchange'))
                    ->getOptionLabelFromRecordUsing(
                        fn ($record) => $record->symbol.' ('.($record->market_type?->value ?? 'UNCLASSIFIED').')',
                    )
                    ->searchable()
                    ->required()
                    ->disabled(fn (?Signal $record) => $record?->isPublished() ?? false),
                Forms\Components\Select::make('direction')
                    ->options(collect(SignalDirection::cases())->mapWithKeys(fn ($c) => [$c->value => $c->value]))
                    ->required()
                    ->disabled(fn (?Signal $record) => $record?->isPublished() ?? false),
                Forms\Components\Select::make('timeframe')
                    ->options(collect(CandleInterval::timeframeMap())->mapWithKeys(fn ($interval, $timeframe) => [$timeframe => $timeframe]))
                    ->required()
                    ->disabled(fn (?Signal $record) => $record?->isPublished() ?? false),
                Forms\Components\Select::make('risk_level')
                    ->options(collect(RiskLevel::cases())->mapWithKeys(fn ($c) => [$c->value => $c->value]))
                    ->required(),
                Forms\Components\TextInput::make('entry_min')->numeric()->required()
                    ->disabled(fn (?Signal $record) => $record?->isPublished() ?? false),
                Forms\Components\TextInput::make('entry_max')->numeric()->required()
                    ->disabled(fn (?Signal $record) => $record?->isPublished() ?? false),
                Forms\Components\TextInput::make('stop_loss')->numeric()->required()
                    ->disabled(fn (?Signal $record) => $record?->isPublished() ?? false),
                Forms\Components\DateTimePicker::make('expires_at')->required(),
                Forms\Components\Textarea::make('rationale')->required()->rows(4)->columnSpanFull(),
                Forms\Components\Repeater::make('targets')
                    ->relationship()
                    ->schema([
                        Forms\Components\TextInput::make('sequence')->numeric()->required(),
                        Forms\Components\TextInput::make('price')->numeric()->required()
                            ->disabled(fn (?Signal $record) => $record?->isPublished() ?? false),
                    ])
                    ->defaultItems(1)
                    ->minItems(1)
                    ->columnSpanFull(),
                Forms\Components\Placeholder::make('public_slug')
                    ->label('Public slug')
                    ->content(fn (?Signal $record) => $record?->public_slug ?? 'Assigned on publish'),
                Forms\Components\Placeholder::make('status')
                    ->content(fn (?Signal $record) => $record?->status->value ?? SignalStatus::Draft->value),
            ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                Tables\Columns\TextColumn::make('public_slug')->searchable()->limit(30),
                Tables\Columns\TextColumn::make('instrument.symbol')->label('Pair'),
                Tables\Columns\TextColumn::make('direction'),
                Tables\Columns\TextColumn::make('status')->badge(),
                Tables\Columns\TextColumn::make('risk_level')->label('Risk'),
                Tables\Columns\TextColumn::make('published_at')->dateTime()->sortable(),
            ])
            ->defaultSort('created_at', 'desc')
            ->actions([
                Tables\Actions\EditAction::make(),
                Tables\Actions\Action::make('publish')
                    ->icon('heroicon-o-megaphone')
                    ->color('success')
                    ->visible(fn (Signal $record) => $record->status === SignalStatus::Draft)
                    ->requiresConfirmation()
                    ->action(function (Signal $record): void {
                        app(SignalPublishService::class)->publish($record->fresh(['targets']), auth()->user());
                        Notification::make()->title('Signal published')->success()->send();
                    }),
                Tables\Actions\Action::make('cancelBeforeEntry')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->visible(fn (Signal $record) => $record->status === SignalStatus::Published)
                    ->form([
                        Forms\Components\Textarea::make('reason')->required(),
                    ])
                    ->action(function (Signal $record, array $data): void {
                        app(SignalCorrectionService::class)->cancelBeforeEntry($record, auth()->user(), $data['reason']);
                        Notification::make()->title('Signal cancelled before entry')->success()->send();
                    }),
                Tables\Actions\Action::make('manualOverride')
                    ->icon('heroicon-o-pencil-square')
                    ->color('warning')
                    ->visible(fn (Signal $record) => $record->isPublished() && ! in_array($record->status, [SignalStatus::Draft, SignalStatus::CancelledBeforeEntry], true))
                    ->form([
                        Forms\Components\Select::make('status')
                            ->options([
                                SignalStatus::Won->value => SignalStatus::Won->value,
                                SignalStatus::Lost->value => SignalStatus::Lost->value,
                                SignalStatus::Ambiguous->value => SignalStatus::Ambiguous->value,
                                SignalStatus::TargetPartial->value => SignalStatus::TargetPartial->value,
                                SignalStatus::ExpiredNotTriggered->value => SignalStatus::ExpiredNotTriggered->value,
                            ])
                            ->required(),
                        Forms\Components\Textarea::make('reason')->required(),
                    ])
                    ->action(function (Signal $record, array $data): void {
                        app(ManualOutcomeOverrideService::class)->override(
                            $record,
                            auth()->user(),
                            SignalStatus::from($data['status']),
                            $data['reason'],
                        );
                        Notification::make()->title('Manual outcome override recorded')->success()->send();
                    }),
                Tables\Actions\Action::make('recalculate')
                    ->icon('heroicon-o-arrow-path')
                    ->visible(fn (Signal $record) => $record->isPublished())
                    ->requiresConfirmation()
                    ->action(function (Signal $record): void {
                        app(SignalRecalculationService::class)->recalculate($record);
                        Notification::make()->title('Signal recalculated')->success()->send();
                    }),
            ])
            ->bulkActions([]);
    }

    public static function getPages(): array
    {
        return [
            'index' => Pages\ListSignals::route('/'),
            'create' => Pages\CreateSignal::route('/create'),
            'edit' => Pages\EditSignal::route('/{record}/edit'),
        ];
    }
}
