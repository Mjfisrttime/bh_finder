<?php

declare(strict_types=1);

namespace App\Services\AI;

use App\Models\SearchLog;
use Illuminate\Support\Carbon;

class AnalyticsEngineService
{
    public function __construct(
        private readonly LinearRegressionModelService $linearModel,
    ) {}

    /**
     * Get seeker average, min, max budget and search volume for a city within the last N days.
     *
     * @return array{avg_budget: int, min_budget: int, max_budget: int, search_count: int}
     */
    public function getAverageBudgetByCity(string $city, int $days = 30): array
    {
        $cityLower = mb_strtolower(trim($city));
        $since = Carbon::now()->subDays(max(1, $days));

        $row = SearchLog::query()
            ->selectRaw('AVG(budget) as avg_budget, MIN(budget) as min_budget, MAX(budget) as max_budget, COUNT(*) as search_count')
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->where('searched_at', '>=', $since)
            ->whereNotNull('budget')
            ->where('budget', '>', 0)
            ->first();

        $searchCount = (int) ($row?->search_count ?? 0);

        return [
            'avg_budget' => $searchCount > 0 ? (int) round((float) $row->avg_budget) : 0,
            'min_budget' => $searchCount > 0 ? (int) $row->min_budget : 0,
            'max_budget' => $searchCount > 0 ? (int) $row->max_budget : 0,
            'search_count' => $searchCount,
        ];
    }

    /**
     * Get exact counts and percentages of searches requesting each amenity in a city within the last N days.
     *
     * @return array{
     *     wifi_count: int,
     *     ac_count: int,
     *     bathroom_count: int,
     *     kitchen_count: int,
     *     parking_count: int,
     *     wifi_pct: int,
     *     ac_pct: int,
     *     bathroom_pct: int,
     *     kitchen_pct: int,
     *     parking_pct: int,
     *     total_searches: int
     * }
     */
    public function getAmenityDemandByCity(string $city, int $days = 30): array
    {
        $cityLower = mb_strtolower(trim($city));
        $since = Carbon::now()->subDays(max(1, $days));

        $row = SearchLog::query()
            ->selectRaw('
                COUNT(*) as total_searches,
                SUM(CASE WHEN wants_wifi = 1 THEN 1 ELSE 0 END) as wifi_count,
                SUM(CASE WHEN wants_ac = 1 THEN 1 ELSE 0 END) as ac_count,
                SUM(CASE WHEN wants_bathroom = 1 THEN 1 ELSE 0 END) as bathroom_count,
                SUM(CASE WHEN wants_kitchen = 1 THEN 1 ELSE 0 END) as kitchen_count,
                SUM(CASE WHEN wants_parking = 1 THEN 1 ELSE 0 END) as parking_count
            ')
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->where('searched_at', '>=', $since)
            ->first();

        $total = (int) ($row?->total_searches ?? 0);

        if ($total === 0) {
            return [
                'wifi_count' => 0,
                'ac_count' => 0,
                'bathroom_count' => 0,
                'kitchen_count' => 0,
                'parking_count' => 0,
                'wifi_pct' => 0,
                'ac_pct' => 0,
                'bathroom_pct' => 0,
                'kitchen_pct' => 0,
                'parking_pct' => 0,
                'total_searches' => 0,
            ];
        }

        $wifiCount = (int) $row->wifi_count;
        $acCount = (int) $row->ac_count;
        $bathroomCount = (int) $row->bathroom_count;
        $kitchenCount = (int) $row->kitchen_count;
        $parkingCount = (int) $row->parking_count;

        return [
            'wifi_count' => $wifiCount,
            'ac_count' => $acCount,
            'bathroom_count' => $bathroomCount,
            'kitchen_count' => $kitchenCount,
            'parking_count' => $parkingCount,
            'wifi_pct' => (int) round(($wifiCount / $total) * 100),
            'ac_pct' => (int) round(($acCount / $total) * 100),
            'bathroom_pct' => (int) round(($bathroomCount / $total) * 100),
            'kitchen_pct' => (int) round(($kitchenCount / $total) * 100),
            'parking_pct' => (int) round(($parkingCount / $total) * 100),
            'total_searches' => $total,
        ];
    }

    /**
     * Get the top N popular 500-peso budget buckets for a city within the last N days.
     *
     * @return list<array{price_range: int, label: string, search_count: int}>
     */
    public function getPopularBudgetRanges(string $city, int $limit = 5, int $days = 30): array
    {
        $cityLower = mb_strtolower(trim($city));
        $limit = max(1, $limit);
        $since = Carbon::now()->subDays(max(1, $days));

        $budgets = SearchLog::query()
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->where('searched_at', '>=', $since)
            ->whereNotNull('budget')
            ->where('budget', '>', 0)
            ->pluck('budget');

        if ($budgets->isEmpty()) {
            return [];
        }

        /** @var array<int, int> $buckets */
        $buckets = [];

        foreach ($budgets as $budget) {
            $bucket = (int) (floor(((int) $budget) / 500) * 500);
            $buckets[$bucket] = ($buckets[$bucket] ?? 0) + 1;
        }

        $items = [];
        foreach ($buckets as $priceRange => $count) {
            $items[] = [
                'price_range' => $priceRange,
                'label' => '₱'.number_format($priceRange).' - ₱'.number_format($priceRange + 499),
                'search_count' => $count,
            ];
        }

        usort(
            $items,
            static fn (array $a, array $b): int => ($b['search_count'] <=> $a['search_count'])
                ?: ($a['price_range'] <=> $b['price_range']),
        );

        return array_slice($items, 0, $limit);
    }

    /**
     * Get overall market search statistics for a city within the last N days.
     *
     * @return array{
     *     total_searches: int,
     *     avg_budget: int,
     *     min_budget: int,
     *     max_budget: int,
     *     search_days: int
     * }
     */
    public function getMarketStats(string $city, int $days = 30): array
    {
        $cityLower = mb_strtolower(trim($city));
        $since = Carbon::now()->subDays(max(1, $days));

        $row = SearchLog::query()
            ->selectRaw('
                COUNT(*) as total_searches,
                AVG(CASE WHEN budget > 0 THEN budget ELSE NULL END) as avg_budget,
                MIN(CASE WHEN budget > 0 THEN budget ELSE NULL END) as min_budget,
                MAX(CASE WHEN budget > 0 THEN budget ELSE NULL END) as max_budget,
                COUNT(DISTINCT DATE(searched_at)) as search_days
            ')
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->where('searched_at', '>=', $since)
            ->first();

        $totalSearches = (int) ($row?->total_searches ?? 0);

        return [
            'total_searches' => $totalSearches,
            'avg_budget' => $row?->avg_budget !== null ? (int) round((float) $row->avg_budget) : 0,
            'min_budget' => $row?->min_budget !== null ? (int) $row->min_budget : 0,
            'max_budget' => $row?->max_budget !== null ? (int) $row->max_budget : 0,
            'search_days' => (int) ($row?->search_days ?? 0),
        ];
    }

    /**
     * Aggregate complete city market analysis with stats, amenity demand, budget ranges, and AI model status.
     *
     * @return array{
     *     city: string,
     *     stats: array{total_searches: int, avg_budget: int, min_budget: int, max_budget: int, search_days: int},
     *     amenities: array{wifi_count: int, ac_count: int, bathroom_count: int, kitchen_count: int, parking_count: int, wifi_pct: int, ac_pct: int, bathroom_pct: int, kitchen_pct: int, parking_pct: int, total_searches: int},
     *     budget_ranges: list<array{price_range: int, label: string, search_count: int}>,
     *     ai_model: array<string, mixed>
     * }
     */
    public function getMarketAnalysis(string $city): array
    {
        $city = trim($city);

        return [
            'city' => $city,
            'stats' => $this->getMarketStats($city),
            'amenities' => $this->getAmenityDemandByCity($city),
            'budget_ranges' => $this->getPopularBudgetRanges($city, 5),
            'ai_model' => $this->linearModel->loadModel($city, null),
        ];
    }
}
