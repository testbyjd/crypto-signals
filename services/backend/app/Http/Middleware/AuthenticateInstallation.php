<?php

namespace App\Http\Middleware;

use App\Domain\Installations\InstallationSecretHasher;
use App\Models\Installation;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AuthenticateInstallation
{
    public function __construct(private readonly InstallationSecretHasher $hasher) {}

    public function handle(Request $request, Closure $next): Response
    {
        $installationId = $request->route('installationId');
        $token = $request->bearerToken();

        if (! is_string($installationId) || $token === null || $token === '') {
            return response()->json([
                'error' => [
                    'code' => 'INSTALLATION_UNAUTHORIZED',
                    'message' => 'A valid installation bearer token is required.',
                ],
            ], 401);
        }

        $installation = Installation::query()->find($installationId);

        if ($installation === null || ! $this->hasher->verify($token, $installation->secret_hash)) {
            return response()->json([
                'error' => [
                    'code' => 'INSTALLATION_UNAUTHORIZED',
                    'message' => 'Installation credentials are invalid.',
                ],
            ], 401);
        }

        $request->attributes->set('installation', $installation);

        return $next($request);
    }
}
