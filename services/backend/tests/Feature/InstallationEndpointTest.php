<?php

namespace Tests\Feature;

use App\Models\Installation;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class InstallationEndpointTest extends TestCase
{
    use RefreshDatabase;

    public function test_installation_registration_returns_secret(): void
    {
        $installationId = (string) Str::uuid();

        $response = $this->postJson('/v1/installations', [
            'id' => $installationId,
            'platform' => 'android',
            'appVersion' => '1.0.0',
            'locale' => 'en-US',
            'timezone' => 'UTC',
            'notificationsEnabled' => true,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.installationId', $installationId)
            ->assertJsonPath('data.notificationsEnabled', true);

        $this->assertNotEmpty($response->json('data.secret'));
        $this->assertDatabaseHas('installations', [
            'id' => $installationId,
            'platform' => 'android',
            'notifications_enabled' => true,
        ]);
    }

    public function test_authenticated_installation_can_update_push_token_and_preferences(): void
    {
        [$installationId, $secret] = $this->registerInstallation();

        $this->putJson("/v1/installations/{$installationId}/push-token", [
            'fcmToken' => 'dev-token-123',
        ], [
            'Authorization' => 'Bearer '.$secret,
        ])->assertOk()
            ->assertJsonPath('data.pushTokenRegistered', true);

        $this->putJson("/v1/installations/{$installationId}/preferences", [
            'categoriesEnabled' => ['signal_updates'],
            'quietHoursStart' => '22:00',
            'quietHoursEnd' => '07:00',
            'subscribedInstruments' => ['BTCUSDT'],
        ], [
            'Authorization' => 'Bearer '.$secret,
        ])->assertOk()
            ->assertJsonPath('data.categoriesEnabled', ['signal_updates'])
            ->assertJsonPath('data.subscribedInstruments', ['BTCUSDT']);
    }

    public function test_installation_delete_is_idempotent_for_credentials(): void
    {
        [$installationId, $secret] = $this->registerInstallation();

        $this->deleteJson("/v1/installations/{$installationId}", [], [
            'Authorization' => 'Bearer '.$secret,
        ])->assertOk()
            ->assertJsonPath('data.deleted', true);

        $this->assertDatabaseMissing('installations', ['id' => $installationId]);

        $this->deleteJson("/v1/installations/{$installationId}", [], [
            'Authorization' => 'Bearer '.$secret,
        ])->assertUnauthorized();
    }

    public function test_installation_cannot_mutate_another_installation(): void
    {
        [$installationId, $secret] = $this->registerInstallation();
        $otherId = (string) Str::uuid();

        $this->putJson("/v1/installations/{$otherId}", [
            'notificationsEnabled' => false,
        ], [
            'Authorization' => 'Bearer '.$secret,
        ])->assertUnauthorized();

        $this->assertNull(Installation::query()->find($otherId));
    }

    /**
     * @return array{0: string, 1: string}
     */
    private function registerInstallation(): array
    {
        $installationId = (string) Str::uuid();

        $response = $this->postJson('/v1/installations', [
            'id' => $installationId,
            'platform' => 'android',
        ]);

        return [$installationId, (string) $response->json('data.secret')];
    }
}
