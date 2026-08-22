<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Public legal / support URLs
    |--------------------------------------------------------------------------
    |
    | Leave blank to serve the in-app HTML pages under APP_URL (/legal/...).
    | Owner must set absolute public HTTPS URLs before Play submission.
    |
    */
    'entity_name' => env('LEGAL_ENTITY_NAME', '[FINAL LEGAL DEVELOPER / ENTITY NAME]'),
    'privacy_email' => env('LEGAL_PRIVACY_EMAIL', '[PRIVACY EMAIL]'),
    'support_email' => env('LEGAL_SUPPORT_EMAIL', '[SUPPORT EMAIL]'),
    'public_website' => env('LEGAL_PUBLIC_WEBSITE', '[PUBLIC WEBSITE]'),
    'hosting_provider' => env('LEGAL_HOSTING_PROVIDER', '[HOSTING PROVIDER / INFRASTRUCTURE PROCESSORS]'),
    'publish_date' => env('LEGAL_PUBLISH_DATE', '[PUBLISH DATE]'),

    'privacy_policy_url' => env('LEGAL_PRIVACY_POLICY_URL'),
    'risk_disclosure_url' => env('LEGAL_RISK_DISCLOSURE_URL'),
    'support_url' => env('LEGAL_SUPPORT_URL'),

    /*
    |--------------------------------------------------------------------------
    | Retention (must match privacy policy)
    |--------------------------------------------------------------------------
    */
    'installation_inactivity_days' => (int) env('INSTALLATION_INACTIVITY_DAYS', 90),
    'log_retention_days' => (int) env('LOG_RETENTION_DAYS', 30),

    /*
     * Flip to true (LEGAL_RELEASE_READY=true) only once every owner placeholder
     * in the legal documents has been replaced. It arms the release-readiness
     * assertions in LegalPagesReleaseReadinessTest, which otherwise skip.
     */
    'release_ready' => env('LEGAL_RELEASE_READY', false),

];
