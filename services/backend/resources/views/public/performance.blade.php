@extends('layouts.public')

@section('title', 'Performance')

@section('content')
    <div class="card">
        <h1>Performance (30 days)</h1>
        @if($snapshot)
            <p class="muted">Methodology version {{ $snapshot->methodology_version }} · calculated {{ $snapshot->calculated_at->utc()->toIso8601String() }}</p>
            <table>
                <tr><th>Sample size</th><td>{{ $snapshot->sample_size }}</td></tr>
                <tr><th>Wins</th><td>{{ $snapshot->wins }}</td></tr>
                <tr><th>Losses</th><td>{{ $snapshot->losses }}</td></tr>
                <tr><th>Expired</th><td>{{ $snapshot->expired_count }}</td></tr>
                <tr><th>Cancelled</th><td>{{ $snapshot->cancelled_count }}</td></tr>
                <tr><th>Not triggered</th><td>{{ $snapshot->not_triggered_count }}</td></tr>
                <tr><th>Ambiguous</th><td>{{ $snapshot->ambiguous_count }}</td></tr>
                <tr><th>Win rate</th><td>{{ $snapshot->win_rate !== null ? number_format((float) $snapshot->win_rate * 100, 2).'%' : 'N/A' }}</td></tr>
            </table>
        @else
            <p>No performance snapshot published yet.</p>
        @endif
    </div>

    <div class="card">
        <h2>Methodology and exclusions</h2>
        <p>{{ $exclusionsNote }}</p>
    </div>
@endsection
