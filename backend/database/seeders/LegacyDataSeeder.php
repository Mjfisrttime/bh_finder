<?php

namespace Database\Seeders;

use App\Models\User;
use finfo;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;

class LegacyDataSeeder extends Seeder
{
    /**
     * Legacy tables imported in strict foreign-key dependency order.
     *
     * @var list<string>
     */
    private const IMPORT_ORDER = [
        'users',
        'boarding_houses',
        'rooms',
        'room_tier_classifications',
        'model_weights',
        'model_weights_tiered',
        'model_training_log',
        'search_logs',
        'training_data',
    ];

    /**
     * Seed legacy records, demo QA accounts, and room photos.
     */
    public function run(): void
    {
        $this->importLegacySqlDump();
        $this->ensureDefaultAccounts();
        $this->copyLegacyRoomPhotos();
    }

    private function importLegacySqlDump(): void
    {
        $candidates = [
            database_path('seeders/data/bh_finder_legacy.sql'),
            base_path('../bh_finder (6).sql'),
        ];

        $sqlPath = null;
        foreach ($candidates as $candidate) {
            if (File::exists($candidate)) {
                $sqlPath = $candidate;
                break;
            }
        }

        if ($sqlPath === null) {
            $this->command?->warn('Legacy SQL dump not found; skipping legacy import.');

            return;
        }

        $sqlContent = File::get($sqlPath);
        $parsedByTable = $this->parseInsertStatements($sqlContent);

        Schema::disableForeignKeyConstraints();

        try {
            foreach (self::IMPORT_ORDER as $table) {
                $rows = $parsedByTable[$table] ?? [];

                if ($rows === []) {
                    continue;
                }

                foreach (array_chunk($rows, 100) as $chunk) {
                    DB::table($table)->insertOrIgnore($chunk);
                }
            }
        } finally {
            Schema::enableForeignKeyConstraints();
        }
    }

    private function ensureDefaultAccounts(): void
    {
        $seedAdminEmail = trim((string) env('SEED_ADMIN_EMAIL', ''));
        $seedAdminPassword = (string) env('SEED_ADMIN_PASSWORD', '');

        if ($seedAdminEmail !== '' && $seedAdminPassword !== '') {
            $admin = User::query()->firstOrNew(['email' => $seedAdminEmail]);

            if (! $admin->exists) {
                $admin->forceFill([
                    'email' => $seedAdminEmail,
                    'password' => Hash::make($seedAdminPassword),
                    'role' => 'admin',
                    'full_name' => (string) env('SEED_ADMIN_NAME', 'BH Finder Admin'),
                    'phone' => (string) env('SEED_ADMIN_PHONE', '09170000001'),
                ])->save();
            }
        }

        if (! app()->environment(['local', 'testing'])) {
            return;
        }

        $defaultAccounts = [
            [
                'email' => 'admin@bhfinder.test',
                'password' => Hash::make('password123'),
                'role' => 'admin',
                'full_name' => 'BH Finder Admin',
                'phone' => '09170000001',
            ],
            [
                'email' => 'owner@bhfinder.test',
                'password' => Hash::make('password123'),
                'role' => 'owner',
                'full_name' => 'Demo Owner',
                'phone' => '09170000002',
            ],
        ];

        foreach ($defaultAccounts as $account) {
            $user = User::query()->firstOrNew(['email' => $account['email']]);

            if (! $user->exists) {
                $user->forceFill($account)->save();
            }
        }
    }

    private function copyLegacyRoomPhotos(): void
    {
        $candidates = [
            database_path('seeders/data/rooms'),
            base_path('../owner/uploads/rooms'),
        ];

        $sourceDir = null;
        foreach ($candidates as $candidate) {
            if (File::isDirectory($candidate)) {
                $sourceDir = $candidate;
                break;
            }
        }

        $destDir = storage_path('app/public/rooms');

        File::ensureDirectoryExists($destDir);

        if ($sourceDir === null) {
            return;
        }

        $allowedExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
        $allowedMimes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'];
        $finfo = new finfo(FILEINFO_MIME_TYPE);

        foreach (File::files($sourceDir) as $file) {
            $extension = strtolower($file->getExtension());
            if (! in_array($extension, $allowedExtensions, true)) {
                continue;
            }

            $mimeType = $finfo->file($file->getPathname());
            if (! is_string($mimeType) || ! in_array(strtolower($mimeType), $allowedMimes, true)) {
                continue;
            }

            $destPath = $destDir.DIRECTORY_SEPARATOR.$file->getFilename();

            if (! File::exists($destPath)) {
                File::copy($file->getPathname(), $destPath);
            }
        }
    }

    /**
     * Extract INSERT INTO statements for allow-listed legacy tables into structured row arrays.
     *
     * @return array<string, list<array<string, mixed>>>
     */
    private function parseInsertStatements(string $sql): array
    {
        $allowed = array_flip(self::IMPORT_ORDER);
        $result = [];

        $offset = 0;
        $length = strlen($sql);

        while (preg_match('/INSERT\s+INTO\s+`([a-zA-Z0-9_]+)`\s*\(([^)]+)\)\s*VALUES\s*/i', $sql, $matches, PREG_OFFSET_CAPTURE, $offset)) {
            $table = $matches[1][0];
            $columnsRaw = $matches[2][0];
            $valuesStart = $matches[0][1] + strlen($matches[0][0]);

            $statementEnd = $this->findStatementTerminator($sql, $valuesStart, $length);
            $offset = $statementEnd + 1;

            if (! isset($allowed[$table])) {
                continue;
            }

            $columns = array_map(
                static fn (string $col): string => trim($col, " \t\n\r\0\x0B`"),
                explode(',', $columnsRaw),
            );

            $valuesSection = substr($sql, $valuesStart, $statementEnd - $valuesStart);
            $tuples = $this->parseValueTuples($valuesSection);

            foreach ($tuples as $values) {
                if (count($values) !== count($columns)) {
                    continue;
                }

                $result[$table][] = array_combine($columns, $values);
            }
        }

        return $result;
    }

    private function findStatementTerminator(string $sql, int $start, int $length): int
    {
        $inQuote = false;
        $escaped = false;

        for ($i = $start; $i < $length; $i++) {
            $ch = $sql[$i];

            if ($inQuote) {
                if ($escaped) {
                    $escaped = false;

                    continue;
                }

                if ($ch === '\\') {
                    $escaped = true;

                    continue;
                }

                if ($ch === "'") {
                    if ($i + 1 < $length && $sql[$i + 1] === "'") {
                        $i++;

                        continue;
                    }
                    $inQuote = false;
                }

                continue;
            }

            if ($ch === "'") {
                $inQuote = true;
            } elseif ($ch === ';') {
                return $i;
            }
        }

        return $length;
    }

    /**
     * Parse SQL VALUES tuples `(a, 'b', NULL), (c, 'd', 1)` into PHP arrays.
     *
     * @return list<list<mixed>>
     */
    private function parseValueTuples(string $valuesSection): array
    {
        $rows = [];
        $len = strlen($valuesSection);
        $i = 0;

        while ($i < $len) {
            while ($i < $len && $valuesSection[$i] !== '(') {
                $i++;
            }

            if ($i >= $len) {
                break;
            }

            // Skip opening '('
            $i++;
            $tuple = [];

            while ($i < $len) {
                while ($i < $len && ctype_space($valuesSection[$i])) {
                    $i++;
                }

                if ($i >= $len) {
                    break;
                }

                if ($valuesSection[$i] === "'") {
                    $i++;
                    $buf = '';

                    while ($i < $len) {
                        $ch = $valuesSection[$i];

                        if ($ch === '\\' && $i + 1 < $len) {
                            $next = $valuesSection[$i + 1];
                            $buf .= match ($next) {
                                'n' => "\n",
                                'r' => "\r",
                                't' => "\t",
                                '0' => "\0",
                                default => $next,
                            };
                            $i += 2;

                            continue;
                        }

                        if ($ch === "'") {
                            if ($i + 1 < $len && $valuesSection[$i + 1] === "'") {
                                $buf .= "'";
                                $i += 2;

                                continue;
                            }
                            $i++;
                            break;
                        }

                        $buf .= $ch;
                        $i++;
                    }

                    $tuple[] = $buf;
                } else {
                    $tokenStart = $i;

                    while ($i < $len && $valuesSection[$i] !== ',' && $valuesSection[$i] !== ')') {
                        $i++;
                    }

                    $raw = trim(substr($valuesSection, $tokenStart, $i - $tokenStart));
                    $tuple[] = $this->castSqlLiteral($raw);
                }

                while ($i < $len && ctype_space($valuesSection[$i])) {
                    $i++;
                }

                if ($i < $len && $valuesSection[$i] === ',') {
                    $i++;

                    continue;
                }

                if ($i < $len && $valuesSection[$i] === ')') {
                    $i++;
                    break;
                }
            }

            if ($tuple !== []) {
                $rows[] = $tuple;
            }
        }

        return $rows;
    }

    private function castSqlLiteral(string $raw): mixed
    {
        if (strcasecmp($raw, 'NULL') === 0) {
            return null;
        }

        if (preg_match('/^-?\d+$/', $raw) === 1) {
            return (int) $raw;
        }

        if (is_numeric($raw)) {
            return (float) $raw;
        }

        return $raw;
    }
}
