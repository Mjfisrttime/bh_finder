<?php

declare(strict_types=1);

namespace Tests\Unit;

use App\Models\BoardingHouse;
use App\Models\ModelTrainingLog;
use App\Models\ModelWeight;
use App\Models\ModelWeightTiered;
use App\Models\Room;
use App\Models\RoomTierClassification;
use App\Models\SearchLog;
use App\Models\TrainingData;
use App\Models\User;
use App\Services\AI\AITrainingOrchestratorService;
use App\Services\AI\AnalyticsEngineService;
use App\Services\AI\HybridPricingEngineService;
use App\Services\AI\LinearRegressionModelService;
use App\Services\AI\RecommendationEngineService;
use App\Services\AI\RoomTierClassifierService;
use App\Services\AI\SearchLoggerService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use InvalidArgumentException;
use Tests\TestCase;

class AIEngineTest extends TestCase
{
    use RefreshDatabase;

    private LinearRegressionModelService $linearModel;

    private RoomTierClassifierService $classifier;

    private AnalyticsEngineService $analytics;

    private HybridPricingEngineService $hybrid;

    private RecommendationEngineService $recommender;

    private AITrainingOrchestratorService $orchestrator;

    private SearchLoggerService $searchLogger;

    protected function setUp(): void
    {
        parent::setUp();

        $this->linearModel = app(LinearRegressionModelService::class);
        $this->classifier = app(RoomTierClassifierService::class);
        $this->analytics = app(AnalyticsEngineService::class);
        $this->hybrid = app(HybridPricingEngineService::class);
        $this->recommender = app(RecommendationEngineService::class);
        $this->orchestrator = app(AITrainingOrchestratorService::class);
        $this->searchLogger = app(SearchLoggerService::class);
    }

    public function test_linear_regression_encodes_features_and_enforces_min_samples(): void
    {
        $encoded = $this->linearModel->encodeFeatures([
            'budget' => 5000,
            'wifi' => 1,
            'ac' => false,
            'bathroom' => true,
            'kitchen' => 0,
            'parking' => '1',
        ]);

        $expectedBudget = log1p(5000.0) / log1p(10000.0);
        $this->assertEqualsWithDelta($expectedBudget, $encoded['budget'], 1e-9);
        $this->assertSame(0.5, $encoded['wifi']);
        $this->assertSame(0.0, $encoded['ac']);
        $this->assertSame(0.5, $encoded['bathroom']);
        $this->assertSame(0.0, $encoded['kitchen']);
        $this->assertSame(0.5, $encoded['parking']);

        // Negative budget clamps safely to 0
        $negEncoded = $this->linearModel->encodeFeatures(['budget' => -500]);
        $this->assertSame(0.0, $negEncoded['budget']);

        // Insufficient samples for legacy (<20) and tier (<10)
        for ($i = 0; $i < 9; $i++) {
            TrainingData::query()->create([
                'budget' => 3000,
                'wifi' => true,
                'ac' => false,
                'bathroom' => true,
                'kitchen' => false,
                'parking' => false,
                'final_price' => 2800,
                'city' => 'SmallTown',
                'logged_at' => Carbon::now(),
                'tier' => 'MID',
            ]);
        }

        $legacyFail = $this->linearModel->trainModel('SmallTown', null);
        $this->assertFalse($legacyFail['success']);
        $this->assertSame(9, $legacyFail['samples_used']);
        $this->assertNull($this->linearModel->predictPrice('SmallTown', ['budget' => 3000, 'wifi' => 1]));

        $tierFail = $this->linearModel->trainModel('SmallTown', 'MID');
        $this->assertFalse($tierFail['success']);
        $this->assertNull($this->linearModel->predictPrice('SmallTown', ['budget' => 3000, 'wifi' => 1], 'MID'));
    }

    public function test_linear_regression_converges_saves_best_weights_and_atomically_upserts(): void
    {
        // Generate 48 well-conditioned synthetic samples spanning independent amenity combinations
        // and budgets from a clean linear relationship in the encoded feature space:
        // y_norm = 0.05 + 0.25*x_budget + 0.10*x_wifi + 0.26*x_ac + 0.12*x_bathroom + 0.08*x_kitchen + 0.06*x_parking
        $trueFormula = static function (int $budget, bool $wifi, bool $ac, bool $bathroom, bool $kitchen, bool $parking): int {
            $xBudget = log1p((float) $budget) / log1p(10000.0);
            $y = 0.05
                + (0.25 * $xBudget)
                + ($wifi ? 0.10 * 0.5 : 0.0)
                + ($ac ? 0.26 * 0.5 : 0.0)
                + ($bathroom ? 0.12 * 0.5 : 0.0)
                + ($kitchen ? 0.08 * 0.5 : 0.0)
                + ($parking ? 0.06 * 0.5 : 0.0);

            return (int) round(500.0 + ($y * 9500.0));
        };

        $samples = [];
        for ($i = 0; $i < 48; $i++) {
            $budget = 500 + (($i % 10) * 1000);
            $wifi = (($i >> 0) & 1) === 1;
            $ac = (($i >> 1) & 1) === 1;
            $bathroom = (($i >> 2) & 1) === 1;
            $kitchen = (($i >> 3) & 1) === 1;
            $parking = (($i >> 4) & 1) === 1;

            $truePrice = $trueFormula($budget, $wifi, $ac, $bathroom, $kitchen, $parking);
            $samples[] = compact('budget', 'wifi', 'ac', 'bathroom', 'kitchen', 'parking', 'truePrice');

            TrainingData::query()->create([
                'budget' => $budget,
                'wifi' => $wifi,
                'ac' => $ac,
                'bathroom' => $bathroom,
                'kitchen' => $kitchen,
                'parking' => $parking,
                'final_price' => $truePrice,
                'city' => 'SynthCity',
                'logged_at' => Carbon::now()->subMinutes(48 - $i),
                'tier' => 'MID',
            ]);
        }

        // Initial zero-weight MSE baseline (all predictions = 0 -> normalized price_min = 500)
        $initialMse = 0.0;
        foreach ($samples as $s) {
            $y = ($s['truePrice'] - 500) / 9500.0;
            $initialMse += $y * $y;
        }
        $initialMse /= count($samples);

        // Train legacy model (atomic upsert inserts new row into model_weights)
        $legacyResult = $this->linearModel->trainModel('SynthCity', null);
        $this->assertTrue($legacyResult['success']);
        $this->assertSame(48, $legacyResult['samples_used']);
        $this->assertGreaterThan(0, $legacyResult['iterations']);
        $this->assertLessThanOrEqual(500, $legacyResult['iterations']);
        $this->assertNotNull($legacyResult['final_error']);
        $this->assertLessThan($initialMse * 0.05, $legacyResult['final_error']);
        $this->assertGreaterThan(0.0, $legacyResult['final_error']);

        // Verify persisted 6-decimal final_error and weights in model_weights
        $legacyRow = ModelWeight::query()->find('SynthCity');
        $this->assertNotNull($legacyRow);
        $this->assertSame(48, $legacyRow->training_samples);
        $this->assertEqualsWithDelta($legacyResult['final_error'], $legacyRow->final_error, 1e-6);

        // Verify realistic predictions on low-amenity vs high-amenity room
        $expectedBasic = $trueFormula(2500, false, false, false, false, false);
        $expectedPremium = $trueFormula(6000, true, true, true, true, true);

        $basicPred = $this->linearModel->predictPrice('SynthCity', [
            'budget' => 2500,
            'wifi' => false,
            'ac' => false,
            'bathroom' => false,
            'kitchen' => false,
            'parking' => false,
        ]);
        $premiumPred = $this->linearModel->predictPrice('SynthCity', [
            'budget' => 6000,
            'wifi' => true,
            'ac' => true,
            'bathroom' => true,
            'kitchen' => true,
            'parking' => true,
        ]);

        $this->assertNotNull($basicPred);
        $this->assertNotNull($premiumPred);
        $this->assertEqualsWithDelta($expectedBasic, $basicPred, 250);
        $this->assertEqualsWithDelta($expectedPremium, $premiumPred, 250);
        $this->assertGreaterThan($basicPred + 2000, $premiumPred);

        // Re-training legacy model updates in place atomically (still 1 row in model_weights)
        $legacyRetrain = $this->linearModel->trainModel('SynthCity', null);
        $this->assertTrue($legacyRetrain['success']);
        $this->assertSame(1, ModelWeight::query()->where('city', 'SynthCity')->count());

        // Train tiered model (atomic upsert into model_weights_tiered)
        $tierResult = $this->linearModel->trainModel('SynthCity', 'MID');
        $this->assertTrue($tierResult['success']);
        $this->assertSame('MID', $tierResult['tier']);
        $this->assertSame(48, $tierResult['samples_used']);
        $this->assertSame(1, ModelWeightTiered::query()->where('city', 'SynthCity')->where('tier', 'MID')->count());

        // Re-train tiered model updates in place
        $tierRetrain = $this->linearModel->trainModel('SynthCity', 'MID');
        $this->assertTrue($tierRetrain['success']);
        $this->assertSame(1, ModelWeightTiered::query()->where('city', 'SynthCity')->where('tier', 'MID')->count());

        // Verify training log entries have correct model_type
        $this->assertSame(2, ModelTrainingLog::query()->where('city', 'SynthCity')->where('model_type', 'LEGACY')->count());
        $this->assertSame(2, ModelTrainingLog::query()->where('city', 'SynthCity')->where('model_type', 'TIERED')->where('tier', 'MID')->count());
    }

    public function test_room_tier_classifier_midpoint_percentile_reclassification_and_preview(): void
    {
        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'Tandag City']);

        // 5 rooms at distinct prices: 1000, 2000, 3000, 4000, 5000
        $cheapRoom = Room::factory()->for($bh, 'boardingHouse')->create([
            'price' => 1000,
            'status' => 'available',
            'has_wifi' => false,
            'has_ac' => false,
            'has_bathroom' => false,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        foreach ([2000, 3000, 4000] as $price) {
            Room::factory()->for($bh, 'boardingHouse')->create([
                'price' => $price,
                'status' => 'available',
                'has_wifi' => true,
                'has_ac' => false,
                'has_bathroom' => true,
                'has_kitchen' => false,
                'has_parking' => false,
            ]);
        }

        // Highest-priced room with 3 amenities:
        // midpoint percentile = (4 + 0.5*1)/5 = 0.90
        // quality_score = (3/5)*0.6 + 0.90*0.4 = 0.36 + 0.36 = 0.72 >= 0.67 => HIGH!
        // (In legacy code, percentile=1.0 got clobbered to 0.50 -> score=0.56 -> MID!)
        $topRoom = Room::factory()->for($bh, 'boardingHouse')->create([
            'price' => 5000,
            'status' => 'available',
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        $topResult = $this->classifier->classifyRoom($topRoom);
        $this->assertSame('HIGH', $topResult['tier']);
        $this->assertSame('PREMIUM', $topResult['tier_label']);
        $this->assertEqualsWithDelta(0.9, $topResult['price_percentile'], 0.0001);
        $this->assertEqualsWithDelta(0.72, $topResult['quality_score'], 0.01);

        $cheapResult = $this->classifier->classifyRoom($cheapRoom);
        $this->assertSame('LOW', $cheapResult['tier']);
        $this->assertSame('BASIC', $cheapResult['tier_label']);
        $this->assertEqualsWithDelta(0.1, $cheapResult['price_percentile'], 0.0001);
        $this->assertEqualsWithDelta(0.04, $cheapResult['quality_score'], 0.01);

        // Read-through cache test
        $firstGet = $this->classifier->getClassification($cheapRoom);
        $this->assertFalse($firstGet['cached']);
        $this->assertSame('LOW', $firstGet['tier']);

        $secondGet = $this->classifier->getClassification($cheapRoom);
        $this->assertTrue($secondGet['cached']);
        $this->assertSame('LOW', $secondGet['tier']);

        // Edit room to add all 5 amenities & raise price -> classifyAndSave MUST update stale cache
        $cheapRoom->update([
            'price' => 5500,
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => true,
            'has_parking' => true,
        ]);

        $reclassified = $this->classifier->classifyAndSave($cheapRoom);
        $this->assertSame('HIGH', $reclassified['tier']);
        $this->assertSame(5, $reclassified['amenity_count']);
        $this->assertSame('HIGH', RoomTierClassification::query()->find($cheapRoom->id)?->assigned_tier);

        // estimateTierFromAmenities is non-persistent
        $countBefore = RoomTierClassification::query()->count();
        $previewLow = $this->classifier->estimateTierFromAmenities([
            'has_wifi' => false,
            'has_ac' => false,
            'has_bathroom' => false,
            'has_kitchen' => false,
            'has_parking' => false,
        ], $bh);
        $previewHigh = $this->classifier->estimateTierFromAmenities([
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => true,
            'has_parking' => false,
        ], $bh);

        $this->assertSame('LOW', $previewLow['tier']);
        $this->assertSame('BASIC', $previewLow['tier_label']);
        $this->assertEqualsWithDelta(0.20, $previewLow['quality_score'], 0.01);

        $this->assertSame('HIGH', $previewHigh['tier']);
        $this->assertSame('PREMIUM', $previewHigh['tier_label']);
        $this->assertEqualsWithDelta(0.68, $previewHigh['quality_score'], 0.01);
        $this->assertSame($countBefore, RoomTierClassification::query()->count());

        // Single room city -> midpoint percentile is 0.5
        $soloBh = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'SoloCity']);
        $soloRoom = Room::factory()->for($soloBh, 'boardingHouse')->create([
            'price' => 4000,
            'status' => 'available',
            'has_wifi' => true,
            'has_ac' => false,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);
        $soloResult = $this->classifier->classifyRoom($soloRoom);
        $this->assertEqualsWithDelta(0.5, $soloResult['price_percentile'], 0.0001);
        $this->assertSame('MID', $soloResult['tier']);

        // classifyAllRoomsInCity and getTierStats
        $batch = $this->classifier->classifyAllRoomsInCity('Tandag City');
        $this->assertSame(5, $batch['classified']);
        $stats = $this->classifier->getTierStats('Tandag City');
        $this->assertSame(5, $stats['total']);
        $this->assertArrayHasKey('LOW', $stats['by_tier']);
        $this->assertArrayHasKey('MID', $stats['by_tier']);
        $this->assertArrayHasKey('HIGH', $stats['by_tier']);
        $this->assertSame('STANDARD', $this->classifier->tierLabel(null));
    }

    public function test_analytics_engine_computes_portable_stats_demand_and_budget_buckets(): void
    {
        $now = Carbon::now();

        // 4 recent searches across 2 days
        SearchLog::query()->create([
            'city' => 'San Miguel',
            'budget' => 2200,
            'wants_wifi' => true,
            'wants_ac' => false,
            'wants_bathroom' => true,
            'wants_kitchen' => false,
            'wants_parking' => false,
            'results_count' => 3,
            'searched_at' => $now->copy()->subDays(1),
        ]);
        SearchLog::query()->create([
            'city' => 'San Miguel',
            'budget' => 2400,
            'wants_wifi' => true,
            'wants_ac' => true,
            'wants_bathroom' => true,
            'wants_kitchen' => false,
            'wants_parking' => false,
            'results_count' => 5,
            'searched_at' => $now->copy()->subDays(1),
        ]);
        SearchLog::query()->create([
            'city' => 'San Miguel',
            'budget' => 3600,
            'wants_wifi' => true,
            'wants_ac' => true,
            'wants_bathroom' => false,
            'wants_kitchen' => true,
            'wants_parking' => false,
            'results_count' => 4,
            'searched_at' => $now->copy()->subDays(3),
        ]);
        SearchLog::query()->create([
            'city' => 'San Miguel',
            'budget' => 3800,
            'wants_wifi' => false,
            'wants_ac' => false,
            'wants_bathroom' => false,
            'wants_kitchen' => false,
            'wants_parking' => true,
            'results_count' => 2,
            'searched_at' => $now->copy()->subDays(3),
        ]);

        // Old search (> 30 days ago) should be excluded
        SearchLog::query()->create([
            'city' => 'San Miguel',
            'budget' => 9999,
            'wants_wifi' => true,
            'wants_ac' => true,
            'wants_bathroom' => true,
            'wants_kitchen' => true,
            'wants_parking' => true,
            'results_count' => 1,
            'searched_at' => $now->copy()->subDays(45),
        ]);

        $avg = $this->analytics->getAverageBudgetByCity('San Miguel');
        $this->assertSame(3000, $avg['avg_budget']);
        $this->assertSame(2200, $avg['min_budget']);
        $this->assertSame(3800, $avg['max_budget']);
        $this->assertSame(4, $avg['search_count']);

        $demand = $this->analytics->getAmenityDemandByCity('San Miguel');
        $this->assertSame(4, $demand['total_searches']);
        $this->assertSame(75, $demand['wifi_pct']);
        $this->assertSame(50, $demand['ac_pct']);
        $this->assertSame(50, $demand['bathroom_pct']);
        $this->assertSame(25, $demand['kitchen_pct']);
        $this->assertSame(25, $demand['parking_pct']);

        $buckets = $this->analytics->getPopularBudgetRanges('San Miguel', 5);
        $this->assertCount(2, $buckets);
        $this->assertSame(2000, $buckets[0]['price_range']);
        $this->assertSame(2, $buckets[0]['search_count']);
        $this->assertSame(3500, $buckets[1]['price_range']);
        $this->assertSame(2, $buckets[1]['search_count']);

        $stats = $this->analytics->getMarketStats('San Miguel');
        $this->assertSame(4, $stats['total_searches']);
        $this->assertSame(3000, $stats['avg_budget']);
        $this->assertSame(2, $stats['search_days']);

        $analysis = $this->analytics->getMarketAnalysis('San Miguel');
        $this->assertSame('San Miguel', $analysis['city']);
        $this->assertArrayHasKey('stats', $analysis);
        $this->assertArrayHasKey('amenities', $analysis);
        $this->assertArrayHasKey('budget_ranges', $analysis);
        $this->assertArrayHasKey('ai_model', $analysis);
    }

    public function test_hybrid_pricing_engine_all_four_stages_no_leakage_and_symmetric_status(): void
    {
        $owner = User::factory()->owner()->create();

        // --- Stage 4b: Baseline fallback (empty city, only the target room exists) ---
        $bhEmpty = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'BaselineCity']);
        $soloRoom = Room::factory()->for($bhEmpty, 'boardingHouse')->create([
            'price' => 3000,
            'has_wifi' => true,
            'has_ac' => false,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        $baselinePred = $this->hybrid->predictForRoom($soloRoom);
        $this->assertSame('baseline', $baselinePred['method']);
        $this->assertSame(3000, $baselinePred['recommended_price']);
        $this->assertSame(2550, $baselinePred['min_price']);
        $this->assertSame(3450, $baselinePred['max_price']);
        $this->assertSame('optimal', $baselinePred['price_status']);
        $this->assertSame('keep', $baselinePred['adjustment']['direction']);

        // --- Stage 4a: 365-day search_logs fallback (>= 5 rows) ---
        for ($i = 0; $i < 6; $i++) {
            SearchLog::query()->create([
                'city' => 'BaselineCity',
                'budget' => 4200,
                'wants_wifi' => true,
                'wants_ac' => false,
                'wants_bathroom' => true,
                'wants_kitchen' => false,
                'wants_parking' => false,
                'results_count' => 1,
                'searched_at' => Carbon::now()->subDays(100),
            ]);
        }

        $searchLogPred = $this->hybrid->predictForRoom($soloRoom);
        $this->assertSame('search_logs', $searchLogPred['method']);
        $this->assertSame(4200, $searchLogPred['recommended_price']);
        $this->assertSame(6, $searchLogPred['data_points']);
        $this->assertSame('low', $searchLogPred['price_status']);
        $this->assertSame('increase', $searchLogPred['adjustment']['direction']);

        // --- Stage 3b: City peer-room average (1-2 peer rooms) ---
        $bhStage3 = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'MarketCity']);
        $peer1 = Room::factory()->for($bhStage3, 'boardingHouse')->create([
            'price' => 2500,
            'has_wifi' => true,
            'has_ac' => false,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);
        $target3 = Room::factory()->for($bhStage3, 'boardingHouse')->create([
            'price' => 4500,
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => true,
            'has_parking' => false,
        ]);

        $cityAvgPred = $this->hybrid->predictForRoom($target3);
        $this->assertSame('city_avg', $cityAvgPred['method']);
        $this->assertSame(1, $cityAvgPred['data_points']);

        // --- Stage 3a: Tier average (>= 3 classified peer rooms in same tier) ---
        $this->classifier->classifyAndSave($target3);
        $targetTier = RoomTierClassification::query()->find($target3->id)->assigned_tier;
        for ($i = 0; $i < 3; $i++) {
            $peer = Room::factory()->for($bhStage3, 'boardingHouse')->create([
                'price' => 4000,
                'has_wifi' => true,
                'has_ac' => true,
                'has_bathroom' => true,
                'has_kitchen' => true,
                'has_parking' => false,
            ]);
            RoomTierClassification::query()->upsert([[
                'room_id' => $peer->id,
                'city' => 'MarketCity',
                'amenity_count' => 4,
                'quality_score' => 0.80,
                'assigned_tier' => $targetTier,
                'classified_at' => Carbon::now()->format('Y-m-d H:i:s'),
            ]], ['room_id'], ['city', 'amenity_count', 'quality_score', 'assigned_tier', 'classified_at']);
        }

        $tierAvgPred = $this->hybrid->predictForRoom($target3);
        $this->assertSame('tier_avg', $tierAvgPred['method']);
        $this->assertSame(4000, $tierAvgPred['recommended_price']);
        $this->assertGreaterThanOrEqual(3, $tierAvgPred['data_points']);

        // --- Stage 2: Legacy ML model (>= 20 samples, confidence capped at 75) ---
        ModelWeight::query()->create([
            'city' => 'MarketCity',
            'w_budget' => 0.15,
            'w_wifi' => 0.08,
            'w_ac' => 0.12,
            'w_bathroom' => 0.06,
            'w_kitchen' => 0.04,
            'w_parking' => 0.03,
            'bias' => 0.10,
            'training_samples' => 100,
            'final_error' => 0.005,
            'last_trained' => Carbon::now(),
        ]);

        $this->hybrid->clearMemoCache();
        $legacyPred = $this->hybrid->predictForRoom($target3);
        $this->assertSame('ml_legacy', $legacyPred['method']);
        $this->assertLessThanOrEqual(75, $legacyPred['confidence']);

        // --- Stage 1: Tiered ML model (>= 10 samples) + ZERO TARGET LEAKAGE TEST ---
        ModelWeightTiered::query()->create([
            'city' => 'MarketCity',
            'tier' => $targetTier,
            'w_budget' => 0.25,
            'w_wifi' => 0.10,
            'w_ac' => 0.15,
            'w_bathroom' => 0.05,
            'w_kitchen' => 0.05,
            'w_parking' => 0.02,
            'bias' => 0.08,
            'training_samples' => 50,
            'final_error' => 0.004,
            'last_trained' => Carbon::now(),
            'model_version' => 'v2',
        ]);

        $this->hybrid->clearMemoCache();
        $tieredPredLowPrice = $this->hybrid->predictForRoom($target3);
        $this->assertSame('ml_tiered', $tieredPredLowPrice['method']);

        // Mutate room price dramatically without changing cached tier/amenities:
        // Recommended price MUST NOT change (proving zero target leakage from rooms.price!)
        $target3->price = 8900.00;
        $target3->save();

        $tieredPredHighPrice = $this->hybrid->predictForRoom($target3);
        $this->assertSame('ml_tiered', $tieredPredHighPrice['method']);
        $this->assertSame($tieredPredLowPrice['recommended_price'], $tieredPredHighPrice['recommended_price']);
        $this->assertSame('high', $tieredPredHighPrice['price_status']);
        $this->assertSame('decrease', $tieredPredHighPrice['adjustment']['direction']);

        // --- Preview endpoint service ---
        $preview = $this->hybrid->predictPreview($bhStage3, [
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => true,
            'has_parking' => false,
        ], 2);

        $this->assertSame($targetTier, $preview['tier']);
        $this->assertSame('ml_tiered', $preview['mode']);
        $this->assertSame('ml_tiered', $preview['method']);
        $this->assertSame((int) round($preview['price'] * 0.85), $preview['min_price']);
        $this->assertSame((int) round($preview['price'] * 1.15), $preview['max_price']);

        // --- Symmetric price status checks ---
        $this->assertSame('unknown', $this->hybrid->getPriceStatus(3000, 0));
        $this->assertSame('unknown', $this->hybrid->getPriceStatus(0, 3000));
        $this->assertSame('optimal', $this->hybrid->getPriceStatus(3000, 3000));
        $this->assertSame('optimal', $this->hybrid->getPriceStatus(3300, 3000)); // +10.0%
        $this->assertSame('optimal', $this->hybrid->getPriceStatus(2700, 3000)); // -10.0%
        $this->assertSame('high', $this->hybrid->getPriceStatus(3301, 3000));    // > +10%
        $this->assertSame('low', $this->hybrid->getPriceStatus(2699, 3000));     // < -10%

        // --- City model status ---
        $status = $this->hybrid->getCityModelStatus('MarketCity');
        $this->assertTrue($status['legacy']['can_predict']);
        $this->assertTrue($status['tiers'][$targetTier]['can_predict']);
        $this->assertArrayHasKey('tier_stats', $status);
    }

    public function test_recommendation_engine_zero_amenity_100_percent_and_ranking(): void
    {
        $owner = User::factory()->owner()->create();
        $bhTandag = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'Tandag City']);
        $bhSanMiguel = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'San Miguel']);

        $perfectRoom = Room::factory()->for($bhTandag, 'boardingHouse')->create([
            'price' => 2500,
            'status' => 'available',
            'has_wifi' => true,
            'has_ac' => false,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        $pricierSameCity = Room::factory()->for($bhTandag, 'boardingHouse')->create([
            'price' => 3000,
            'status' => 'available',
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        $otherCityRoom = Room::factory()->for($bhSanMiguel, 'boardingHouse')->create([
            'price' => 2000,
            'status' => 'available',
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => true,
            'has_parking' => true,
        ]);

        // Occupied room must be excluded from recommendations
        Room::factory()->for($bhTandag, 'boardingHouse')->occupied()->create(['price' => 1500]);

        // 0-amenity search MUST achieve 100% score (fixing legacy 70% cap bug!)
        $zeroAmenityScore = $this->recommender->calculateMatchScore($perfectRoom, [
            'city' => 'tandag city', // case-insensitive check
            'max_budget' => 3000,
        ]);

        $this->assertSame(100, $zeroAmenityScore['match_score']);
        $this->assertSame('perfect', $zeroAmenityScore['badge_level']);
        $this->assertSame([
            'price_score' => 100,
            'location_score' => 100,
            'amenity_score' => 100,
        ], $zeroAmenityScore['score_breakdown']);

        // Partial amenity + price ratio tiers:
        // ratio = 2700 / 3000 = 0.90 -> price_score 80
        // city match -> location_score 100
        // wanted wifi+ac+parking (3), room has wifi+ac (2) -> amenity_score = round(2/3*100) = 67
        // weighted = 80*0.4 + 100*0.3 + 67*0.3 = 32 + 30 + 20.1 = 82.1 -> 82 ('high')
        $partialScore = $this->recommender->calculateMatchScore($pricierSameCity, [
            'city' => 'Tandag City',
            'max_budget' => 2700,
            'wifi' => true,
            'ac' => true,
            'parking' => true,
        ]);
        $this->assertSame(80, $partialScore['score_breakdown']['price_score']);
        $this->assertSame(100, $partialScore['score_breakdown']['location_score']);
        $this->assertSame(67, $partialScore['score_breakdown']['amenity_score']);
        $this->assertSame(82, $partialScore['match_score']);
        $this->assertSame('high', $partialScore['badge_level']);

        // Verify all remaining price ratio tiers (0.8 -> 60, 0.6 -> 40, <0.6 -> 0)
        $this->assertSame(60, $this->recommender->calculateMatchScore($pricierSameCity, ['city' => 'Tandag City', 'max_budget' => 2400])['score_breakdown']['price_score']);
        $this->assertSame(40, $this->recommender->calculateMatchScore($pricierSameCity, ['city' => 'Tandag City', 'max_budget' => 1800])['score_breakdown']['price_score']);
        $this->assertSame(0, $this->recommender->calculateMatchScore($pricierSameCity, ['city' => 'Tandag City', 'max_budget' => 1500])['score_breakdown']['price_score']);

        // Cross-city recommendations (cityOnly = false): returns all 3 available rooms,
        // tie-breaking 100-score Tandag rooms by price ascending (2500 before 3000), other city last
        $allRecs = $this->recommender->getRecommendations([
            'city' => 'Tandag City',
            'max_budget' => 3000,
        ], 100, false);

        $this->assertCount(3, $allRecs);
        $this->assertSame($perfectRoom->id, $allRecs[0]->id);
        $this->assertSame($pricierSameCity->id, $allRecs[1]->id);
        $this->assertSame($otherCityRoom->id, $allRecs[2]->id);
        $this->assertSame(100, $allRecs[0]->match_score);
        $this->assertSame(70, $allRecs[2]->match_score);

        // Missing room tiers were auto-classified during getRecommendations
        $this->assertSame(3, RoomTierClassification::query()->count());

        // City-only recommendations (cityOnly = true) excludes San Miguel room
        $cityOnlyRecs = $this->recommender->getRecommendations([
            'city' => 'Tandag City',
            'max_budget' => 3000,
        ], 100, true);

        $this->assertCount(2, $cityOnlyRecs);
        $this->assertTrue($cityOnlyRecs->every(fn (Room $r): bool => $r->boardingHouse->city === 'Tandag City'));
    }

    public function test_search_logger_prevents_cross_city_poisoning_and_orchestrator_auto_trains(): void
    {
        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'San Miguel']);
        $room = Room::factory()->for($bh, 'boardingHouse')->create([
            'price' => 3200,
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        // Log search
        $log = $this->searchLogger->logSearch([
            'city' => 'Tandag City',
            'max_budget' => 4000,
            'wifi' => true,
            'ac' => true,
        ], 5, $owner->id);

        $this->assertSame('Tandag City', $log->city);
        $this->assertSame(4000, $log->budget);
        $this->assertTrue($log->wants_wifi);
        $this->assertTrue($log->wants_ac);
        $this->assertFalse($log->wants_parking);

        // Reject invalid room price (< 500)
        $badRoom = Room::factory()->for($bh, 'boardingHouse')->create(['price' => 300]);
        $badClick = $this->searchLogger->logClickTrainingData($badRoom, ['city' => 'San Miguel', 'budget' => 2000]);
        $this->assertFalse($badClick['logged']);
        $this->assertSame(0, TrainingData::query()->count());

        // Seed 19 prior samples in San Miguel so the 20th click triggers auto-training!
        for ($i = 0; $i < 19; $i++) {
            TrainingData::query()->create([
                'budget' => 2500 + ($i * 150),
                'wifi' => ($i % 2) === 0,
                'ac' => ($i % 3) === 0,
                'bathroom' => true,
                'kitchen' => false,
                'parking' => false,
                'final_price' => 2200 + ($i * 120),
                'city' => 'San Miguel',
                'logged_at' => Carbon::now()->subMinutes(20 - $i),
                'room_id' => $room->id,
                'tier' => 'MID',
            ]);
        }

        // User searched in "Tandag City" but clicked a room in "San Miguel":
        // MUST record city = "San Miguel" (anti cross-city poisoning) and trigger auto-train at 20 samples!
        $clickResult = $this->searchLogger->logClickTrainingData($room, [
            'city' => 'Tandag City',
            'budget' => 4000,
            'wifi' => true,
            'ac' => true,
        ]);

        $this->assertTrue($clickResult['logged']);
        $this->assertSame('San Miguel', $clickResult['city']);
        $this->assertNotNull($clickResult['tier']);
        $this->assertTrue($clickResult['training_triggered']);

        $latestTd = TrainingData::query()->orderByDesc('id')->first();
        $this->assertSame('San Miguel', $latestTd?->city);
        $this->assertSame($room->id, $latestTd?->room_id);
        $this->assertSame(1, ModelWeight::query()->where('city', 'San Miguel')->count());
        $this->assertSame(1, ModelWeightTiered::query()->where('city', 'San Miguel')->where('tier', 'MID')->count());

        // Immediately after training (0 new samples, < 1 hour): shouldTrain MUST be false
        $checkRecent = $this->orchestrator->shouldTrain('San Miguel');
        $this->assertFalse($checkRecent['should_train']);

        // Future timestamp (timezone skew check): MUST NOT trigger false positive (fixes DateTime::diff invert bug)
        ModelWeight::query()->where('city', 'San Miguel')->update([
            'last_trained' => Carbon::now()->addHours(2)->format('Y-m-d H:i:s'),
        ]);
        $checkFuture = $this->orchestrator->shouldTrain('San Miguel');
        $this->assertFalse($checkFuture['should_train']);
        $this->assertLessThan(0.0, $checkFuture['hours_since_last_train']);

        // Past > 1 hour ago: shouldTrain MUST be true
        ModelWeight::query()->where('city', 'San Miguel')->update([
            'last_trained' => Carbon::now()->subMinutes(65)->format('Y-m-d H:i:s'),
        ]);
        $checkCooldown = $this->orchestrator->shouldTrain('San Miguel');
        $this->assertTrue($checkCooldown['should_train']);

        // Recently trained (< 1h) BUT 10 new samples added AFTER last_trained: shouldTrain MUST be true
        $trainedAt = Carbon::now()->subMinutes(5);
        TrainingData::query()->where('city', 'San Miguel')->update([
            'logged_at' => $trainedAt->copy()->subMinutes(10)->format('Y-m-d H:i:s'),
        ]);
        ModelWeight::query()->where('city', 'San Miguel')->update([
            'last_trained' => $trainedAt->format('Y-m-d H:i:s'),
            'training_samples' => 20,
        ]);
        for ($i = 0; $i < 10; $i++) {
            TrainingData::query()->create([
                'budget' => 3500,
                'wifi' => true,
                'ac' => false,
                'bathroom' => true,
                'kitchen' => false,
                'parking' => false,
                'final_price' => 3000,
                'city' => 'San Miguel',
                'logged_at' => Carbon::now(),
                'tier' => 'MID',
            ]);
        }
        $checkBatch = $this->orchestrator->shouldTrain('San Miguel');
        $this->assertTrue($checkBatch['should_train']);
        $this->assertSame(10, $checkBatch['new_samples']);

        // Admin AI status report and Artisan command
        $adminStatus = $this->orchestrator->getAdminAiStatus();
        $this->assertSame(1, $adminStatus['summary']['total_cities']);
        $this->assertSame(30, $adminStatus['summary']['total_training_samples']);
        $this->assertNotEmpty($adminStatus['recent_logs']);

        $this->artisan('ai:train', ['city' => 'San Miguel'])
            ->assertSuccessful();
    }

    public function test_should_train_does_not_infinite_loop_above_max_samples_and_respects_lock(): void
    {
        $baseTime = Carbon::now()->subMinutes(15);
        $rows = [];
        for ($i = 0; $i < 520; $i++) {
            $rows[] = [
                'budget' => 2500 + (($i % 6) * 500),
                'wifi' => ($i % 2) === 0 ? 1 : 0,
                'ac' => ($i % 3) === 0 ? 1 : 0,
                'bathroom' => 1,
                'kitchen' => 0,
                'parking' => 0,
                'final_price' => 2200 + (($i % 6) * 400),
                'city' => 'BigCity',
                'logged_at' => $baseTime->copy()->subSeconds(520 - $i)->format('Y-m-d H:i:s'),
                'room_id' => null,
                'tier' => 'MID',
            ];
        }
        foreach (array_chunk($rows, 100) as $chunk) {
            TrainingData::query()->insert($chunk);
        }

        // Initial train caps training_samples at MAX_SAMPLES (500) even though 520 rows exist
        $trainResult = $this->orchestrator->autoTrainIfNeeded('BigCity');
        $this->assertTrue($trainResult['triggered']);
        $this->assertSame(LinearRegressionModelService::MAX_SAMPLES, $trainResult['legacy']['samples_used']);

        // Immediately after training, shouldTrain MUST be false (0 new samples after last_trained, NOT 520 - 500 = 20!)
        $postCheck = $this->orchestrator->shouldTrain('BigCity');
        $this->assertFalse($postCheck['should_train']);
        $this->assertSame(520, $postCheck['total_samples']);
        $this->assertSame(0, $postCheck['new_samples']);

        // Add 10 genuinely new samples after last_trained -> triggers retraining
        $afterTrain = Carbon::now()->addSeconds(2);
        for ($i = 0; $i < 10; $i++) {
            TrainingData::query()->create([
                'budget' => 3500,
                'wifi' => true,
                'ac' => true,
                'bathroom' => true,
                'kitchen' => false,
                'parking' => false,
                'final_price' => 3200,
                'city' => 'BigCity',
                'logged_at' => $afterTrain->copy()->addSeconds($i),
                'tier' => 'MID',
            ]);
        }

        $afterNewSamples = $this->orchestrator->shouldTrain('BigCity');
        $this->assertTrue($afterNewSamples['should_train']);
        $this->assertSame(10, $afterNewSamples['new_samples']);

        // Concurrency lock: if another worker holds the training lock, autoTrainIfNeeded returns immediately
        $lockKey = 'ai:train:'.sha1('bigcity');
        $lock = Cache::lock($lockKey, 120);
        $this->assertTrue($lock->get());

        try {
            $blocked = $this->orchestrator->autoTrainIfNeeded('BigCity');
            $this->assertFalse($blocked['triggered']);
            $this->assertSame('Training already in progress.', $blocked['reason']);
        } finally {
            $lock->release();
        }

        // Once lock is released, autoTrainIfNeeded succeeds
        $unblocked = $this->orchestrator->autoTrainIfNeeded('BigCity');
        $this->assertTrue($unblocked['triggered']);
    }

    public function test_v1_tiered_weights_are_rejected_and_finite_guards_hold(): void
    {
        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'LegacyV1City']);
        $room = Room::factory()->for($bh, 'boardingHouse')->create([
            'price' => 3000,
            'has_wifi' => true,
            'has_ac' => false,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);
        $this->classifier->classifyAndSave($room);
        $tier = RoomTierClassification::query()->findOrFail($room->id)->assigned_tier;

        // Seed broken legacy v1 tiered weights (e.g. raw-budget scaled weights that would output ₱640)
        ModelWeightTiered::query()->create([
            'city' => 'LegacyV1City',
            'tier' => $tier,
            'w_budget' => 0.0001,
            'w_wifi' => 0.001,
            'w_ac' => 0.001,
            'w_bathroom' => 0.001,
            'w_kitchen' => 0.001,
            'w_parking' => 0.001,
            'bias' => 0.01,
            'training_samples' => 40,
            'final_error' => 0.002,
            'last_trained' => Carbon::now(),
            'model_version' => 'v1',
        ]);

        $loadedV1 = $this->linearModel->loadModel('LegacyV1City', $tier);
        $this->assertSame('v1', $loadedV1['model_version']);
        $this->assertFalse($loadedV1['can_predict']);
        $this->assertNull($this->linearModel->predictPrice('LegacyV1City', ['budget' => 3000, 'wifi' => true], $tier));

        // HybridPricingEngine MUST NOT use broken v1 weights (falls back to baseline = 3000)
        $prediction = $this->hybrid->predictForRoom($room);
        $this->assertSame('baseline', $prediction['method']);
        $this->assertSame(3000, $prediction['recommended_price']);

        // Finite guards on encodeFeatures, predictFromLoadedModel, and trainModel
        $encodedInf = $this->linearModel->encodeFeatures(['budget' => INF]);
        $this->assertTrue(is_finite($encodedInf['budget']));
        $encodedNan = $this->linearModel->encodeFeatures(['budget' => NAN]);
        $this->assertTrue(is_finite($encodedNan['budget']));

        $nanPrediction = $this->linearModel->predictFromLoadedModel([
            'weights' => [
                'budget' => 0.1,
                'wifi' => 0.1,
                'ac' => 0.1,
                'bathroom' => 0.1,
                'kitchen' => 0.1,
                'parking' => 0.1,
            ],
            'bias' => NAN,
            'can_predict' => true,
        ], ['budget' => 3000]);
        $this->assertNull($nanPrediction);

        $this->expectException(InvalidArgumentException::class);
        $this->linearModel->trainModel('LegacyV1City', null, NAN);
    }

    public function test_hybrid_pricing_memoizes_seeker_budget_and_models_per_request(): void
    {
        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'MemoCity']);

        $rooms = Room::factory()->count(5)->for($bh, 'boardingHouse')->create([
            'price' => 3000,
            'has_wifi' => true,
            'has_ac' => false,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        foreach ($rooms as $room) {
            $this->classifier->classifyAndSave($room);
            $room->load(['boardingHouse', 'tierClassification']);
        }

        $tier = $rooms->first()->tierClassification->assigned_tier;
        ModelWeightTiered::query()->create([
            'city' => 'MemoCity',
            'tier' => $tier,
            'w_budget' => 0.2,
            'w_wifi' => 0.1,
            'w_ac' => 0.1,
            'w_bathroom' => 0.1,
            'w_kitchen' => 0.05,
            'w_parking' => 0.05,
            'bias' => 0.05,
            'training_samples' => 30,
            'final_error' => 0.003,
            'last_trained' => Carbon::now(),
            'model_version' => 'v2',
        ]);

        SearchLog::query()->create([
            'city' => 'MemoCity',
            'budget' => 3500,
            'results_count' => 5,
            'searched_at' => Carbon::now(),
        ]);

        $freshHybrid = app(HybridPricingEngineService::class);

        DB::flushQueryLog();
        DB::enableQueryLog();
        try {
            foreach ($rooms as $room) {
                $res = $freshHybrid->predictForRoom($room);
                $this->assertSame('ml_tiered', $res['method']);
            }
            $queries = DB::getQueryLog();
        } finally {
            DB::disableQueryLog();
        }

        $searchLogQueries = array_filter($queries, static fn (array $q): bool => str_contains((string) $q['query'], 'search_logs'));
        $modelQueries = array_filter($queries, static fn (array $q): bool => str_contains((string) $q['query'], 'model_weights_tiered'));

        $this->assertCount(1, $searchLogQueries);
        $this->assertCount(1, $modelQueries);
    }

    public function test_orchestrator_deduplicates_cities_case_insensitively(): void
    {
        $owner = User::factory()->owner()->create();
        BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'Tandag City']);
        BoardingHouse::factory()->for($owner, 'owner')->create(['city' => 'tandag city']);

        TrainingData::query()->create([
            'budget' => 3000,
            'wifi' => true,
            'ac' => false,
            'bathroom' => true,
            'kitchen' => false,
            'parking' => false,
            'final_price' => 2800,
            'city' => 'TANDAG CITY',
            'logged_at' => Carbon::now(),
            'tier' => 'MID',
        ]);

        $status = $this->orchestrator->getAdminAiStatus();
        $this->assertSame(1, $status['summary']['total_cities']);
        $this->assertCount(1, $status['cities']);
        $this->assertSame(1, $status['cities'][0]['total_samples']);

        $batch = $this->orchestrator->trainAllCities(false);
        $this->assertSame(1, $batch['cities_processed']);
    }
}
