<?php

namespace App\Domain\Installations;

class InstallationSecretHasher
{
    public function hash(string $secret): string
    {
        return hash('sha256', $secret);
    }

    public function verify(string $secret, string $hash): bool
    {
        return hash_equals($hash, $this->hash($secret));
    }
}
