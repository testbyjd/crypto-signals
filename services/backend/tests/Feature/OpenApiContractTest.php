<?php

namespace Tests\Feature;

use App\Models\Signal;
use Database\Seeders\DatabaseSeeder;
use GuzzleHttp\Psr7\Response;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use League\OpenAPIValidation\PSR7\OperationAddress;
use League\OpenAPIValidation\PSR7\ValidatorBuilder;
use Tests\TestCase;

class OpenApiContractTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_health_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/health', $this->getJson('/v1/health'));
    }

    public function test_bootstrap_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/bootstrap', $this->getJson('/v1/bootstrap'));
    }

    public function test_home_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/home', $this->getJson('/v1/home'));
    }

    public function test_signals_feed_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/signals', $this->getJson('/v1/signals'));
    }

    public function test_signal_detail_matches_contract(): void
    {
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');
        $this->assertNotNull($slug);

        $this->assertMatchesContract(
            'GET',
            '/v1/signals/{publicSlug}',
            $this->getJson('/v1/signals/'.$slug),
        );
    }

    public function test_signal_candles_match_contract(): void
    {
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');
        $this->assertNotNull($slug);

        $this->assertMatchesContract(
            'GET',
            '/v1/signals/{publicSlug}/candles',
            $this->getJson('/v1/signals/'.$slug.'/candles'),
        );
    }

    public function test_signal_candle_range_error_matches_contract(): void
    {
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');
        $this->assertNotNull($slug);

        $this->assertMatchesContract(
            'GET',
            '/v1/signals/{publicSlug}/candles',
            $this->getJson('/v1/signals/'.$slug.'/candles?from=not-a-timestamp'),
            422,
        );
    }

    public function test_performance_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/performance', $this->getJson('/v1/performance'));
    }

    public function test_spot_performance_breakdown_matches_contract(): void
    {
        $this->assertMatchesContract(
            'GET',
            '/v1/performance',
            $this->getJson('/v1/performance?range=all&market_type=spot'),
        );
    }

    public function test_futures_performance_breakdown_matches_contract(): void
    {
        $this->assertMatchesContract(
            'GET',
            '/v1/performance',
            $this->getJson('/v1/performance?range=all&market_type=futures'),
        );
    }

    public function test_market_tickers_matches_contract(): void
    {
        $this->assertMatchesContract(
            'GET',
            '/v1/markets/tickers',
            $this->getJson('/v1/markets/tickers?symbols=BTCUSDT,ETHUSDT'),
        );
    }

    public function test_market_instruments_match_contract(): void
    {
        $this->assertMatchesContract(
            'GET',
            '/v1/markets/instruments',
            $this->getJson('/v1/markets/instruments'),
        );
    }

    public function test_daily_brief_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/content/daily-brief', $this->getJson('/v1/content/daily-brief'));
    }

    public function test_legal_content_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/content/legal', $this->getJson('/v1/content/legal'));
    }

    public function test_installation_register_matches_contract(): void
    {
        $installationId = (string) Str::uuid();

        $this->assertMatchesContract(
            'POST',
            '/v1/installations',
            $this->postJson('/v1/installations', [
                'id' => $installationId,
                'platform' => 'android',
            ]),
        );
    }

    public function test_installation_update_matches_contract(): void
    {
        $installationId = (string) Str::uuid();
        $register = $this->postJson('/v1/installations', [
            'id' => $installationId,
            'platform' => 'android',
        ]);
        $secret = (string) $register->json('data.secret');

        $this->assertMatchesContract(
            'PUT',
            '/v1/installations/{installationId}',
            $this->putJson("/v1/installations/{$installationId}", [
                'notificationsEnabled' => true,
            ], ['Authorization' => 'Bearer '.$secret]),
        );
    }

    public function test_installation_push_token_matches_contract(): void
    {
        [$installationId, $secret] = $this->registerInstallationForContract();

        $this->assertMatchesContract(
            'PUT',
            '/v1/installations/{installationId}/push-token',
            $this->putJson("/v1/installations/{$installationId}/push-token", [
                'fcmToken' => 'contract-test-token',
            ], ['Authorization' => 'Bearer '.$secret]),
        );
    }

    public function test_installation_preferences_matches_contract(): void
    {
        [$installationId, $secret] = $this->registerInstallationForContract();

        $this->assertMatchesContract(
            'PUT',
            '/v1/installations/{installationId}/preferences',
            $this->putJson("/v1/installations/{$installationId}/preferences", [
                'quietHoursStart' => '22:00',
                'quietHoursEnd' => '07:00',
            ], ['Authorization' => 'Bearer '.$secret]),
        );
    }

    public function test_installation_delete_matches_contract(): void
    {
        [$installationId, $secret] = $this->registerInstallationForContract();

        $this->assertMatchesContract(
            'DELETE',
            '/v1/installations/{installationId}',
            $this->deleteJson("/v1/installations/{$installationId}", [], [
                'Authorization' => 'Bearer '.$secret,
            ]),
        );
    }

    /**
     * @return array{0: string, 1: string}
     */
    private function registerInstallationForContract(): array
    {
        $installationId = (string) Str::uuid();
        $register = $this->postJson('/v1/installations', [
            'id' => $installationId,
            'platform' => 'android',
        ]);

        return [$installationId, (string) $register->json('data.secret')];
    }

    private function assertMatchesContract(
        string $method,
        string $operationPath,
        TestResponse $response,
        ?int $expectedStatus = null,
    ): void {
        $expectedStatus === null
            ? $response->assertSuccessful()
            : $response->assertStatus($expectedStatus);

        $contractPath = str_starts_with($operationPath, '/v1')
            ? substr($operationPath, 3)
            : $operationPath;

        $validator = (new ValidatorBuilder)
            ->fromYamlFile(dirname(__DIR__, 4).'/contracts/openapi.yaml')
            ->getResponseValidator();

        $validator->validate(
            new OperationAddress($contractPath, strtolower($method)),
            new Response(
                $response->getStatusCode(),
                ['Content-Type' => 'application/json'],
                json_encode($response->json(), JSON_THROW_ON_ERROR),
            ),
        );

        $this->addToAssertionCount(1);
    }
}
