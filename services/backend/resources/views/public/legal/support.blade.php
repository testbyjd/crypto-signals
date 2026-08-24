@extends('layouts.public')

@section('title', 'Support')

@section('content')
    <div class="card">
        <h1>Support and contact</h1>
        <p class="muted">Crypto Signals - Impax24 · Developer: {{ $entityName }}</p>

        <p>Use these contacts for product support and privacy requests. The recovery release has no in-app account, so we may ask for enough technical detail to locate an installation record without collecting unnecessary identity data.</p>

        <ul>
            <li>Support email: <a href="mailto:{{ $supportEmail }}">{{ $supportEmail }}</a></li>
            <li>Privacy email: <a href="mailto:{{ $privacyEmail }}">{{ $privacyEmail }}</a></li>
            <li>Website: {{ $publicWebsite }}</li>
        </ul>

        <h2>Delete device data</h2>
        <p>In the Android app, open <strong>Settings → Data and privacy → Delete device data</strong> to remove the server-side installation record, notification token, and preferences, and to clear local cache and watchlist data.</p>

        <h2>What we do not provide</h2>
        <p>{{ \App\Support\FinancialDisclaimer::TEXT }}</p>
        <p>The App also does not execute trades, hold funds, connect exchange accounts, or process payments.</p>
    </div>
@endsection
