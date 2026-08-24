<?php

namespace Tests\Feature;

use App\Http\Controllers\Api\V1\PerformanceController;
use App\Models\Signal;
use App\Support\FinancialDisclaimer;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FinancialDisclaimerSurfaceTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed(DatabaseSeeder::class);
    }

    public function test_advice_sensitive_api_responses_serve_the_canonical_disclaimer(): void
    {
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');
        $this->assertNotNull($slug);

        $this->getJson('/v1/content/legal')
            ->assertOk()
            ->assertJsonPath('data.financialDisclaimer', FinancialDisclaimer::TEXT);

        $this->getJson('/v1/signals/'.$slug)
            ->assertOk()
            ->assertJsonPath('data.financialDisclaimer', FinancialDisclaimer::TEXT);

        $this->getJson('/v1/performance')
            ->assertOk()
            ->assertJsonPath('data.financialDisclaimer', FinancialDisclaimer::TEXT)
            ->assertJsonPath('data.exclusionsNote', PerformanceController::EXCLUSIONS_NOTE);
    }

    public function test_every_public_web_surface_carries_the_canonical_disclaimer(): void
    {
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');
        $this->assertNotNull($slug);

        foreach ([
            '/signals/'.$slug,
            '/performance',
            '/legal/privacy',
            '/legal/risk',
            '/legal/support',
        ] as $path) {
            $this->get($path)
                ->assertOk()
                ->assertSeeText(FinancialDisclaimer::TEXT);
        }

        $this->get('/performance')
            ->assertOk()
            ->assertSeeText(PerformanceController::EXCLUSIONS_NOTE);
    }

    public function test_legal_and_store_drafts_carry_the_canonical_wording(): void
    {
        $root = dirname(__DIR__, 4);

        foreach ([
            'docs/legal/RISK_DISCLOSURE_DRAFT.md',
            'docs/legal/PRIVACY_POLICY_DRAFT.md',
            'docs/STORE_LISTING_DRAFT.md',
        ] as $path) {
            $contents = file_get_contents($root.'/'.$path);
            $this->assertIsString($contents);
            $this->assertStringContainsString(FinancialDisclaimer::TEXT, $contents);
        }

        $compliance = file_get_contents($root.'/docs/PLAY_RECOVERY_AND_COMPLIANCE.md');
        $this->assertIsString($compliance);
        $this->assertStringContainsString(
            'The declaration describes functionality; the legal disclosure explains limits and risk.',
            $compliance,
        );
    }
}
