<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use Illuminate\View\View;

class LegalPageController extends Controller
{
    public function show(string $type): View
    {
        $views = [
            'privacy' => 'public.legal.privacy',
            'risk' => 'public.legal.risk',
            'support' => 'public.legal.support',
        ];

        abort_unless(isset($views[$type]), 404);

        return view($views[$type], [
            'entityName' => config('legal.entity_name'),
            'privacyEmail' => config('legal.privacy_email'),
            'supportEmail' => config('legal.support_email'),
            'publicWebsite' => config('legal.public_website'),
            'hostingProvider' => config('legal.hosting_provider'),
            'publishDate' => config('legal.publish_date'),
            'inactivityDays' => (int) config('legal.installation_inactivity_days', 90),
            'logRetentionDays' => (int) config('legal.log_retention_days', 30),
        ]);
    }
}
