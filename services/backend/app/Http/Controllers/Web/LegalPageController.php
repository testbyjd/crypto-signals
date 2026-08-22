<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use Illuminate\View\View;

class LegalPageController extends Controller
{
    public function show(string $type): View
    {
        $titles = [
            'privacy' => 'Privacy Policy',
            'risk' => 'Risk Disclosure',
            'support' => 'Support',
        ];

        abort_unless(isset($titles[$type]), 404);

        return view('public.legal', [
            'title' => $titles[$type],
            'type' => $type,
        ]);
    }
}
