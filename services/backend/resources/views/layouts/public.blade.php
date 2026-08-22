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
        a { color: #7cc4ff; }
        header { margin-bottom: 24px; }
        .card { background: #141b27; border: 1px solid #243044; border-radius: 12px; padding: 20px; margin-bottom: 16px; }
        .muted { color: #9aa8bc; }
        .badge { display: inline-block; padding: 2px 8px; border-radius: 999px; background: #243044; font-size: 12px; }
        table { width: 100%; border-collapse: collapse; }
        th, td { text-align: left; padding: 8px 0; border-bottom: 1px solid #243044; }
    </style>
</head>
<body>
<div class="wrap">
    <header>
        <a href="{{ url('/') }}">Crypto Signals - Impax24</a>
        <div class="muted">Transparent trade setups. Not financial advice.</div>
    </header>
    @yield('content')
    <footer class="muted" style="margin-top:32px;font-size:14px;">
        <a href="{{ url('/performance') }}">Performance</a> ·
        <a href="{{ url('/legal/privacy') }}">Privacy</a> ·
        <a href="{{ url('/legal/risk') }}">Risk disclosure</a>
    </footer>
</div>
</body>
</html>
