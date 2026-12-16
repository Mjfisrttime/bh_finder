<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Cross-Origin Resource Sharing (CORS) Configuration
    |--------------------------------------------------------------------------
    */

    'paths' => ['api/*', 'sanctum/csrf-cookie', 'storage/*'],

    'allowed_methods' => ['*'],

    'allowed_origins' => array_values(array_filter(array_map(
        static fn (string $origin): string => rtrim(trim($origin), '/'),
        explode(',', (string) env('FRONTEND_URL', '')),
    ))),

    'allowed_origins_patterns' => array_values(array_filter(array_merge(
        env('APP_ENV', 'production') !== 'production'
            ? ['#^https?://(localhost|127\.0\.0\.1)(:\d+)?$#']
            : [],
        array_map(
            static fn (string $pattern): string => trim($pattern),
            explode(',', (string) env('CORS_ALLOWED_ORIGIN_PATTERNS', '')),
        ),
    ))),

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    'supports_credentials' => false,

];
