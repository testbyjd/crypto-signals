@extends('layouts.public')

@section('title', 'Signal')

@section('content')
    <div class="card">
        <div class="badge">{{ $signal->status->value }}</div>
        <h1>{{ $signal->instrument->symbol }} {{ $signal->direction->value }}</h1>
        <p class="muted">{{ $signal->instrument->exchange->name }} · {{ $signal->instrument->market_type?->value ?? 'UNCLASSIFIED' }} · {{ $signal->timeframe }}</p>
        <p><strong>Entry zone:</strong> {{ number_format((float) $signal->entry_min, 2) }} – {{ number_format((float) $signal->entry_max, 2) }}</p>
        <p><strong>Stop loss:</strong> {{ number_format((float) $signal->stop_loss, 2) }}</p>
        <p><strong>Targets:</strong>
            @foreach($signal->targets as $target)
                TP{{ $target->sequence }} {{ number_format((float) $target->price, 2) }}@if(!$loop->last), @endif
            @endforeach
        </p>
        <p><strong>Risk:</strong> {{ $signal->risk_level->value }}</p>
        <p><strong>Published:</strong> {{ $signal->published_at?->utc()->toIso8601String() }}</p>
        <p><strong>Expires:</strong> {{ $signal->expires_at->utc()->toIso8601String() }}</p>
        <p>{{ $signal->rationale }}</p>
    </div>

    @if($signal->events->isNotEmpty())
        <div class="card">
            <h2>Lifecycle events</h2>
            <table>
                <thead>
                <tr><th>When (UTC)</th><th>Type</th><th>Source</th><th>Price</th></tr>
                </thead>
                <tbody>
                @foreach($signal->events as $event)
                    <tr>
                        <td>{{ $event->occurred_at->utc()->toIso8601String() }}</td>
                        <td>{{ $event->type->value }}</td>
                        <td>{{ $event->source->value }}</td>
                        <td>{{ $event->market_price ? number_format((float) $event->market_price, 2) : '—' }}</td>
                    </tr>
                @endforeach
                </tbody>
            </table>
        </div>
    @endif
@endsection
