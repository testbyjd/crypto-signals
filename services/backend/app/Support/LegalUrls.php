<?php

namespace App\Support;

final class LegalUrls
{
    public static function privacyPolicy(): string
    {
        return self::absoluteOrFallback(
            config('legal.privacy_policy_url'),
            url('/legal/privacy'),
        );
    }

    public static function riskDisclosure(): string
    {
        return self::absoluteOrFallback(
            config('legal.risk_disclosure_url'),
            url('/legal/risk'),
        );
    }

    public static function support(): string
    {
        return self::absoluteOrFallback(
            config('legal.support_url'),
            url('/legal/support'),
        );
    }

    public static function performance(): string
    {
        return url('/performance');
    }

    public static function publicSignalBase(): string
    {
        return url('/signals');
    }

    public static function supportEmail(): string
    {
        return (string) config('legal.support_email');
    }

    private static function absoluteOrFallback(?string $configured, string $fallback): string
    {
        $configured = is_string($configured) ? trim($configured) : '';

        return $configured !== '' ? $configured : $fallback;
    }
}
