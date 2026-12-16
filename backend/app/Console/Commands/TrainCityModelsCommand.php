<?php

declare(strict_types=1);

namespace App\Console\Commands;

use App\Services\AI\AITrainingOrchestratorService;
use Illuminate\Console\Command;

class TrainCityModelsCommand extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'ai:train
                            {city? : Specific city to train (omit for all cities)}
                            {--no-reclassify : Skip reclassifying rooms}';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Classify rooms and train legacy & tiered AI pricing models';

    public function handle(AITrainingOrchestratorService $orchestrator): int
    {
        $cityArg = $this->argument('city');
        $reclassify = ! (bool) $this->option('no-reclassify');

        if (is_string($cityArg) && trim($cityArg) !== '') {
            $city = trim($cityArg);
            $this->info("Training AI pricing models for {$city}...");
            $reports = [$city => $orchestrator->trainCity($city, $reclassify)];
        } else {
            $this->info('Training AI pricing models for all cities...');
            $batch = $orchestrator->trainAllCities($reclassify);
            $reports = $batch['results'];
        }

        if ($reports === []) {
            $this->warn('No cities found in boarding_houses or training_data.');

            return self::SUCCESS;
        }

        $classificationRows = [];
        $modelRows = [];

        foreach ($reports as $city => $report) {
            if ($reclassify && is_array($report['classification'])) {
                $c = $report['classification'];
                $classificationRows[] = [
                    $city,
                    (string) $c['classified'],
                    (string) $c['low'],
                    (string) $c['mid'],
                    (string) $c['high'],
                ];
            }

            $legacy = $report['legacy'];
            $modelRows[] = $this->formatModelRow($city, 'LEGACY', $legacy);

            foreach ($report['tiers'] as $tier => $tierResult) {
                $modelRows[] = $this->formatModelRow($city, (string) $tier, $tierResult);
            }
        }

        if ($classificationRows !== []) {
            $this->newLine();
            $this->line('<comment>Room Tier Classification Summary</comment>');
            $this->table(
                ['City', 'Classified', 'LOW (BASIC)', 'MID (STANDARD)', 'HIGH (PREMIUM)'],
                $classificationRows,
            );
        }

        $this->newLine();
        $this->line('<comment>AI Linear Regression Training Summary</comment>');
        $this->table(
            ['City', 'Model', 'Status', 'Samples', 'Final MSE', 'Iterations', 'Message'],
            $modelRows,
        );

        return self::SUCCESS;
    }

    /**
     * @param  array<string, mixed>  $result
     * @return list<string>
     */
    private function formatModelRow(string $city, string $label, array $result): array
    {
        $success = ! empty($result['success']);
        $finalError = isset($result['final_error']) && $result['final_error'] !== null
            ? number_format((float) $result['final_error'], 6)
            : '—';

        return [
            $city,
            $label,
            $success ? 'TRAINED' : 'SKIPPED',
            (string) ($result['samples_used'] ?? 0),
            $finalError,
            (string) ($result['iterations'] ?? 0),
            (string) ($result['message'] ?? ''),
        ];
    }
}
