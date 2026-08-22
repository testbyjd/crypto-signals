<?php

namespace Tests\Support;

use GuzzleHttp\Psr7\Response;
use League\OpenAPIValidation\PSR7\Exception\ValidationFailed;
use League\OpenAPIValidation\PSR7\OperationAddress;
use League\OpenAPIValidation\PSR7\ResponseValidator;
use League\OpenAPIValidation\PSR7\ValidatorBuilder;
use Symfony\Component\Yaml\Yaml;

class OpenApiContractValidator
{
    private ResponseValidator $validator;

    public function __construct(?string $openApiPath = null)
    {
        $openApiPath ??= dirname(__DIR__, 4).'/contracts/openapi.yaml';
        $this->validator = (new ValidatorBuilder)
            ->fromYamlFile($openApiPath)
            ->getResponseValidator();
    }

    /**
     * @throws ValidationFailed
     */
    public function assertResponseMatchesContract(string $method, string $path, Response $response): void
    {
        $this->validator->validate(
            new OperationAddress($path, strtolower($method)),
            $response,
        );
    }

    public static function yaml(): array
    {
        return Yaml::parseFile(dirname(__DIR__, 4).'/contracts/openapi.yaml');
    }
}
