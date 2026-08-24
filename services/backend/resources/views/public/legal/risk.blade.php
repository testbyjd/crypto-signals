@extends('layouts.public')

@section('title', 'Risk Disclosure')

@section('content')
    <div class="card">
        <h1>Risk Disclosure and Informational-Use Notice</h1>
        <p class="muted">App: Crypto Signals - Impax24 · Effective date: {{ $publishDate }}</p>

        <p>Crypto assets are highly volatile and speculative. Prices may move rapidly, liquidity may disappear, and you may lose part or all of the money you choose to risk.</p>

        <h2>No personalised investment advice</h2>
        <p>{{ \App\Support\FinancialDisclaimer::TEXT }}</p>

        <p>The App provides market information, alerts, and structured trade setups for educational and informational purposes. It does not:</p>
        <ul>
            <li>guarantee profits, accuracy, or future performance</li>
            <li>execute trades</li>
            <li>hold, transfer, or safeguard funds or crypto assets</li>
            <li>connect to your exchange account in the recovery release</li>
            <li>consider your personal financial position, objectives, knowledge, tax situation, or risk tolerance</li>
        </ul>

        <p>A published setup is not a promise that an entry will occur or that any target will be reached. Market gaps, slippage, fees, spreads, funding costs, exchange outages, liquidation, and differences between data sources can cause actual results to differ materially from the App’s tracked methodology.</p>

        <p>Performance shown in the App:</p>
        <ul>
            <li>is based on the documented signal methodology</li>
            <li>is calculated without leverage unless explicitly stated otherwise</li>
            <li>may exclude fees, spread, slippage, funding, taxes, and execution delay</li>
            <li>includes sample sizes and does not guarantee future results</li>
            <li>may classify a same-candle target/stop event as ambiguous when reliable event order is unavailable</li>
        </ul>

        <p>You are solely responsible for deciding whether to trade and for the size and risk of any position. Consider obtaining advice from a qualified professional where appropriate and never risk money you cannot afford to lose.</p>

        <p>By continuing to use the App, you acknowledge that you understand these risks and that you remain responsible for your own decisions.</p>

        <p class="muted">Questions: <a href="mailto:{{ $supportEmail }}">{{ $supportEmail }}</a> · Developer: {{ $entityName }}</p>
    </div>
@endsection
