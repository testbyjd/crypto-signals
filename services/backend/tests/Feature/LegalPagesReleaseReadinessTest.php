<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * The Play listing was removed for an invalid privacy policy, so shipping the
 * public legal pages with unfilled owner placeholders would repeat exactly the
 * failure that caused the removal. These tests are skipped while the owner
 * inputs are still outstanding and fail loudly once the app is configured for
 * release, so the gap cannot be missed at submission time.
 */
class LegalPagesReleaseReadinessTest extends TestCase
{
    use RefreshDatabase;

    private const OWNER_PLACEHOLDERS = [
        '[PRIVACY EMAIL]',
        '[SUPPORT EMAIL]',
        '[PUBLIC WEBSITE]',
        '[PUBLISH DATE]',
        '[LEGAL ENTITY]',
        'REPLACE_WITH',
    ];

    public static function legalPathProvider(): array
    {
        return [
            'privacy' => ['/legal/privacy'],
            'risk' => ['/legal/risk'],
            'support' => ['/legal/support'],
        ];
    }

    #[DataProvider('legalPathProvider')]
    public function test_legal_page_is_reachable(string $path): void
    {
        $this->get($path)->assertOk();
    }

    #[DataProvider('legalPathProvider')]
    public function test_legal_page_carries_no_owner_placeholders_once_configured(string $path): void
    {
        if (config('legal.release_ready') !== true) {
            $this->markTestSkipped(
                'Owner legal inputs are still outstanding. Set LEGAL_RELEASE_READY=true '
                .'once the entity name, contact addresses, website and publish date are filled.'
            );
        }

        $body = $this->get($path)->assertOk()->getContent();

        foreach (self::OWNER_PLACEHOLDERS as $placeholder) {
            $this->assertStringNotContainsString(
                $placeholder,
                $body,
                "{$path} still contains the unfilled owner placeholder {$placeholder}."
            );
        }
    }

    public function test_legal_page_titles_are_not_the_framework_default(): void
    {
        foreach (array_column(self::legalPathProvider(), 0) as $path) {
            $body = $this->get($path)->assertOk()->getContent();
            $this->assertStringNotContainsString('<title>Laravel</title>', $body);
        }
    }
}
