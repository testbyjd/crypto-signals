<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title', 'Crypto Signals') · Crypto Signals</title>
    <style>
        :root { color-scheme: dark; }
        body { font-family: system-ui, sans-serif; margin: 0; background: #0b0f17; color: #e8edf5; line-height: 1.5; }
        .wrap { max-width: 960px; margin: 0 auto; padding: 24px; }
        .wrap > * { min-width: 0; }
        a { color: #7cc4ff; }
        header { margin-bottom: 24px; }
        .card { background: #141b27; border: 1px solid #243044; border-radius: 12px; padding: 20px; margin-bottom: 16px; }
        .disclaimer { background: #211d13; border-color: #695a2d; }
        .disclaimer h2 { margin-top: 0; font-size: 18px; }
        .muted { color: #9aa8bc; }
        .badge { display: inline-block; padding: 2px 8px; border-radius: 999px; background: #243044; font-size: 12px; }
        p, li, a, td, th { overflow-wrap: anywhere; }
        table { display: block; width: 100%; max-width: 100%; overflow-x: auto; border-collapse: collapse; }
        th, td { text-align: left; padding: 8px 0; border-bottom: 1px solid #243044; }
    </style>
</head>
<body>
<div class="wrap">
    <header>
        <a href="{{ url('/') }}">Crypto Signals - Impax24</a>
        <div class="muted">Transparent trade setups and general market analysis.</div>
    </header>
    <aside class="card disclaimer" aria-labelledby="financial-disclaimer-heading">
        <h2 id="financial-disclaimer-heading">Important: no personalised investment advice</h2>
        <p>{{ \App\Support\FinancialDisclaimer::TEXT }}</p>
    </aside>
    @yield('content')
    <footer class="muted" style="margin-top:32px;font-size:14px;">
        <a href="{{ url('/performance') }}">Performance</a> ·
        <a href="{{ url('/legal/privacy') }}">Privacy</a> ·
        <a href="{{ url('/legal/risk') }}">Risk disclosure</a> ·
        <a href="{{ url('/legal/support') }}">Support</a>
    </footer>
</div>
</body>
</html>
