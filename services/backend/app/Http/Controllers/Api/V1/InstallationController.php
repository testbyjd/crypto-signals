<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Installations\InstallationSecretHasher;
use App\Http\Controllers\Controller;
use App\Models\Installation;
use App\Models\InstallationPreference;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class InstallationController extends Controller
{
    public function store(Request $request, InstallationSecretHasher $hasher): JsonResponse
    {
        $validated = $request->validate([
            'id' => ['required', 'uuid'],
            'platform' => ['required', 'string', Rule::in(['android'])],
            'appVersion' => ['nullable', 'string', 'max:32'],
            'locale' => ['nullable', 'string', 'max:16'],
            'timezone' => ['nullable', 'string', 'max:64'],
            'notificationsEnabled' => ['nullable', 'boolean'],
        ]);

        $secret = Str::random(64);

        $installation = Installation::query()->updateOrCreate(
            ['id' => $validated['id']],
            [
                'secret_hash' => $hasher->hash($secret),
                'platform' => $validated['platform'],
                'app_version' => $validated['appVersion'] ?? null,
                'locale' => $validated['locale'] ?? null,
                'timezone' => $validated['timezone'] ?? null,
                'notifications_enabled' => (bool) ($validated['notificationsEnabled'] ?? false),
                'last_seen_at' => now(),
            ],
        );

        InstallationPreference::query()->firstOrCreate(
            ['installation_id' => $installation->id],
            [
                'categories_enabled' => ['signal_updates', 'daily_brief'],
                'subscribed_instruments' => [],
            ],
        );

        return response()->json([
            'data' => [
                'installationId' => $installation->id,
                'secret' => $secret,
                'notificationsEnabled' => $installation->notifications_enabled,
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ], 201);
    }

    public function update(Request $request): JsonResponse
    {
        /** @var Installation $installation */
        $installation = $request->attributes->get('installation');

        $validated = $request->validate([
            'appVersion' => ['nullable', 'string', 'max:32'],
            'locale' => ['nullable', 'string', 'max:16'],
            'timezone' => ['nullable', 'string', 'max:64'],
            'notificationsEnabled' => ['nullable', 'boolean'],
        ]);

        $installation->fill([
            'app_version' => $validated['appVersion'] ?? $installation->app_version,
            'locale' => $validated['locale'] ?? $installation->locale,
            'timezone' => $validated['timezone'] ?? $installation->timezone,
            'notifications_enabled' => array_key_exists('notificationsEnabled', $validated)
                ? (bool) $validated['notificationsEnabled']
                : $installation->notifications_enabled,
            'last_seen_at' => now(),
        ])->save();

        return response()->json([
            'data' => [
                'installationId' => $installation->id,
                'notificationsEnabled' => $installation->notifications_enabled,
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }

    public function updatePushToken(Request $request): JsonResponse
    {
        /** @var Installation $installation */
        $installation = $request->attributes->get('installation');

        $validated = $request->validate([
            'fcmToken' => ['required', 'string', 'max:4096'],
        ]);

        $installation->update([
            'fcm_token_encrypted' => Crypt::encryptString($validated['fcmToken']),
            'last_seen_at' => now(),
        ]);

        return response()->json([
            'data' => [
                'installationId' => $installation->id,
                'pushTokenRegistered' => true,
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }

    public function updatePreferences(Request $request): JsonResponse
    {
        /** @var Installation $installation */
        $installation = $request->attributes->get('installation');

        $validated = $request->validate([
            'categoriesEnabled' => ['nullable', 'array'],
            'categoriesEnabled.*' => ['string', 'max:64'],
            'quietHoursStart' => ['nullable', 'date_format:H:i'],
            'quietHoursEnd' => ['nullable', 'date_format:H:i'],
            'subscribedInstruments' => ['nullable', 'array'],
            'subscribedInstruments.*' => ['string', 'max:32'],
        ]);

        $preferences = InstallationPreference::query()->firstOrCreate(
            ['installation_id' => $installation->id],
            [
                'categories_enabled' => ['signal_updates', 'daily_brief'],
                'subscribed_instruments' => [],
            ],
        );

        if (array_key_exists('categoriesEnabled', $validated)) {
            $preferences->categories_enabled = $validated['categoriesEnabled'];
        }
        if (array_key_exists('quietHoursStart', $validated)) {
            $preferences->quiet_hours_start = $validated['quietHoursStart'];
        }
        if (array_key_exists('quietHoursEnd', $validated)) {
            $preferences->quiet_hours_end = $validated['quietHoursEnd'];
        }
        if (array_key_exists('subscribedInstruments', $validated)) {
            $preferences->subscribed_instruments = $validated['subscribedInstruments'];
        }

        $preferences->save();
        $installation->update(['last_seen_at' => now()]);

        return response()->json([
            'data' => [
                'installationId' => $installation->id,
                'categoriesEnabled' => $preferences->categories_enabled ?? [],
                'quietHoursStart' => $this->formatQuietHour($preferences->quiet_hours_start),
                'quietHoursEnd' => $this->formatQuietHour($preferences->quiet_hours_end),
                'subscribedInstruments' => $preferences->subscribed_instruments ?? [],
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }

    public function destroy(Request $request): JsonResponse
    {
        /** @var Installation $installation */
        $installation = $request->attributes->get('installation');

        $installation->delete();

        return response()->json([
            'data' => [
                'installationId' => $installation->id,
                'deleted' => true,
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }

    private function formatQuietHour(?string $value): ?string
    {
        if ($value === null || $value === '') {
            return null;
        }

        return substr($value, 0, 5);
    }
}
