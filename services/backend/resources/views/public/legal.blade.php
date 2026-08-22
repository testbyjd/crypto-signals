@extends('layouts.public')

@section('content')
    <div class="card">
        <h1>{{ $title }}</h1>
        <p class="muted">Placeholder legal page for local development. Production URLs will be supplied before release.</p>
        <p>This page will host the final {{ strtolower($title) }} content required for Google Play recovery.</p>
    </div>
@endsection
