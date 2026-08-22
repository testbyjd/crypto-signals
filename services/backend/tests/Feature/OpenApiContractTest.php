<?php

namespace Tests\Feature;

use App\Models\Signal;
use Database\Seeders\DatabaseSeeder;
use GuzzleHttp\Psr7\Response;
use Illuminate\Foundation\Testing\RefreshDatabase;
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

    public function test_performance_matches_contract(): void
    {
        $this->assertMatchesContract('GET', '/v1/performance', $this->getJson('/v1/performance'));
    }

    public function test_market_tickers_matches_contract(): void
    {
        $this->assertMatchesContract(
            'GET',
            '/v1/markets/tickers',
            $this->getJson('/v1/markets/tickers?symbols=BTCUSDT,ETHUSDT'),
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

    private function assertMatchesContract(string $method, string $operationPath, TestResponse $response): void
    {
        $response->assertSuccessful();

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
