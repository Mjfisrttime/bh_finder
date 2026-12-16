<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Public\GeocodeSearchRequest;
use App\Support\ApiResponse;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\RateLimiter;
use Throwable;

class GeocodeController extends Controller
{
    private const CACHE_TTL_SECONDS = 86400;

    private const EMPTY_CACHE_TTL_SECONDS = 300;

    private const OUTBOUND_RATE_LIMIT_KEY = 'geocode:nominatim:outbound';

    private const NOMINATIM_URL = 'https://nominatim.openstreetmap.org/search';

    public function search(GeocodeSearchRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $collapsed = preg_replace('/\s+/u', ' ', trim((string) $validated['q']));
        $query = is_string($collapsed) ? $collapsed : trim((string) $validated['q']);
        $countryCodes = strtolower(trim((string) ($validated['countrycodes'] ?? 'ph')));
        $limit = isset($validated['limit']) ? (int) $validated['limit'] : 5;

        $cacheKey = 'geocode:v1:'.sha1(mb_strtolower($query).'|'.$countryCodes.'|'.$limit);

        $cached = Cache::get($cacheKey);
        if (is_array($cached)) {
            return ApiResponse::success([
                'results' => $cached,
            ], 'Geocoding results retrieved from cache.');
        }

        if (RateLimiter::tooManyAttempts(self::OUTBOUND_RATE_LIMIT_KEY, 1)) {
            $retryAfter = max(1, RateLimiter::availableIn(self::OUTBOUND_RATE_LIMIT_KEY));

            return ApiResponse::error(
                'Geocoding service is busy. Please try again in a moment.',
                429,
            )->header('Retry-After', (string) $retryAfter);
        }

        RateLimiter::hit(self::OUTBOUND_RATE_LIMIT_KEY, 1);

        $userAgent = (string) config(
            'services.nominatim.user_agent',
            'BH-Finder-Laravel/2.0 (https://bhfinder.example/contact)',
        );

        try {
            $response = Http::connectTimeout(5)
                ->timeout(10)
                ->withoutRedirecting()
                ->withHeaders([
                    'User-Agent' => $userAgent,
                    'Accept' => 'application/json',
                ])
                ->get(self::NOMINATIM_URL, [
                    'q' => $query,
                    'format' => 'json',
                    'countrycodes' => $countryCodes,
                    'limit' => $limit,
                ]);
        } catch (ConnectionException $e) {
            Log::warning('Nominatim connection failed', ['error' => $e->getMessage()]);

            return ApiResponse::error('Geocoding service is temporarily unavailable.', 503);
        } catch (Throwable $e) {
            Log::warning('Nominatim request failed', ['error' => $e->getMessage()]);

            return ApiResponse::error('Geocoding service is temporarily unavailable.', 503);
        }

        if (! $response->successful()) {
            Log::warning('Nominatim returned non-success status', ['status' => $response->status()]);

            return ApiResponse::error('Geocoding provider returned an error.', 502);
        }

        $payload = $response->json();

        if (! is_array($payload)) {
            return ApiResponse::error('Geocoding provider returned an unexpected response.', 502);
        }

        $results = [];
        foreach ($payload as $item) {
            if (! is_array($item) || ! isset($item['display_name'], $item['lat'], $item['lon'])) {
                continue;
            }

            $results[] = [
                'display_name' => (string) $item['display_name'],
                'lat' => (float) $item['lat'],
                'lon' => (float) $item['lon'],
                'type' => isset($item['type']) ? (string) $item['type'] : null,
            ];
        }

        $ttl = $results === [] ? self::EMPTY_CACHE_TTL_SECONDS : self::CACHE_TTL_SECONDS;
        Cache::put($cacheKey, $results, $ttl);

        return ApiResponse::success([
            'results' => $results,
        ], 'Geocoding search completed.');
    }
}
