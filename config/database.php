<?php
/**
 * ==========================================================
 * BH FINDER - Database Connection (PDO)
 * ==========================================================
 * Reads credentials from .env file if available.
 * Falls back to defaults for local Laragon development.
 * ----------------------------------------------------------
 * File: config/database.php
 */

if (!function_exists('env')) {
    /**
     * Helper to get env value with fallback default.
     */
    function env($key, $default = null)
    {
        $store = (isset($GLOBALS['__bh_finder_env']) && is_array($GLOBALS['__bh_finder_env']))
            ? $GLOBALS['__bh_finder_env']
            : [];

        if (array_key_exists($key, $store)) {
            return $store[$key];
        }

        $sysVal = getenv($key);
        if ($sysVal !== false) {
            return $sysVal;
        }

        return $default;
    }
}

[$pdo, $dbname] = (static function () {
    // ===== Load .env file if it exists =====
    $envFile = __DIR__ . '/../.env';
    $envVars = [];
    if (is_file($envFile) && is_readable($envFile)) {
        $lines = file($envFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
        if ($lines !== false) {
            foreach ($lines as $index => $line) {
                if ($index === 0 && strncmp($line, "\xEF\xBB\xBF", 3) === 0) {
                    $line = substr($line, 3);
                }

                $line = trim($line);
                // Skip blank lines and comments (PHP 7.4+ compatible)
                if ($line === '' || strpos($line, '#') === 0) {
                    continue;
                }
                if (strpos($line, '=') === false) {
                    continue;
                }

                [$key, $value] = explode('=', $line, 2);
                $key = trim($key);
                if ($key === '') {
                    continue;
                }

                $value = trim($value);
                // Strip optional matching surrounding quotes only
                $valueLen = strlen($value);
                if ($valueLen >= 2) {
                    $firstChar = $value[0];
                    $lastChar = $value[$valueLen - 1];
                    if (($firstChar === '"' && $lastChar === '"') || ($firstChar === "'" && $lastChar === "'")) {
                        $value = substr($value, 1, -1);
                    }
                }

                $envVars[$key] = $value;
            }
        }
    }

    $GLOBALS['__bh_finder_env'] = $envVars;

    // ===== Database Credentials =====
    $host = trim((string) env('DB_HOST', 'localhost'));
    if ($host === '') {
        $host = 'localhost';
    }

    $port = trim((string) env('DB_PORT', '3306'));
    if ($port === '') {
        $port = '3306';
    }

    $dbname = trim((string) env('DB_NAME', 'bh_finder'));
    if ($dbname === '') {
        $dbname = 'bh_finder';
    }

    $username = env('DB_USER', 'root');
    $password = env('DB_PASS', '');

    // ===== Connect (with bounded retry for transient MySQL startup errors) =====
    $dsn = "mysql:host=$host;port=$port;dbname=$dbname;charset=utf8mb4";
    $pdoOptions = [
        PDO::ATTR_TIMEOUT => 2,
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ];

    $maxAttempts = 4;
    $retryDelayUs = 500000; // 500ms between retries
    $transientCodes = [2002, 2003, 2006, 2013];
    $deadline = microtime(true) + 4.5;
    $pdo = null;
    $lastException = null;
    $lastDriverCode = null;

    for ($attempt = 1; $attempt <= $maxAttempts; $attempt++) {
        try {
            $pdo = new PDO($dsn, $username, $password, $pdoOptions);
            $lastException = null;
            break;
        } catch (PDOException $e) {
            $lastException = $e;

            $errorInfoCode = (isset($e->errorInfo[1]) && is_numeric($e->errorInfo[1]))
                ? (int) $e->errorInfo[1]
                : null;
            $exceptionCode = is_numeric($e->getCode()) ? (int) $e->getCode() : null;
            $lastDriverCode = ($errorInfoCode !== null && $errorInfoCode !== 0)
                ? $errorInfoCode
                : $exceptionCode;

            $isTransient = in_array($errorInfoCode, $transientCodes, true)
                || in_array($exceptionCode, $transientCodes, true);

            if (
                !$isTransient
                || $attempt >= $maxAttempts
                || (microtime(true) + ($retryDelayUs / 1000000)) >= $deadline
            ) {
                break;
            }

            usleep($retryDelayUs);
        }
    }

    if ($pdo === null) {
        $logCode = $lastDriverCode !== null
            ? (string) $lastDriverCode
            : ($lastException !== null ? (string) $lastException->getCode() : 'unknown');
        $logMessage = $lastException !== null ? $lastException->getMessage() : 'Unknown PDO error';

        error_log(sprintf(
            'Database connection failed [host=%s, port=%s, dbname=%s, code=%s]: %s',
            $host,
            $port,
            $dbname,
            $logCode,
            $logMessage
        ));

        $clientMessage = 'Database connection failed. Please check your configuration.';

        $isLocalDebug = env('APP_ENV', 'production') === 'local'
            && strtolower((string) env('APP_DEBUG', 'false')) === 'true';

        if ($isLocalDebug) {
            if ($lastDriverCode === 2002 || $lastDriverCode === 2003) {
                $clientMessage .= ' Hint: MySQL service may not be running in Laragon (error ' . $lastDriverCode . ').';
            } elseif ($lastDriverCode === 2006 || $lastDriverCode === 2013) {
                $clientMessage .= ' Hint: Connection to MySQL server was lost during startup (error ' . $lastDriverCode . ').';
            } elseif ($lastDriverCode === 1049) {
                $clientMessage .= ' Hint: Database does not exist in the active MySQL server (error 1049).';
            } elseif ($lastDriverCode === 1045) {
                $clientMessage .= ' Hint: Authentication failed — check DB_USER/DB_PASS in .env (error 1045).';
            }
        }

        if (PHP_SAPI === 'cli') {
            fwrite(STDERR, $clientMessage . PHP_EOL);
            exit(1);
        }

        if (!headers_sent()) {
            http_response_code(500);
        }

        $isJsonResponse = false;
        foreach (headers_list() as $header) {
            if (stripos(ltrim($header), 'content-type:') === 0 && stripos($header, 'application/json') !== false) {
                $isJsonResponse = true;
                break;
            }
        }

        if ($isJsonResponse) {
            echo json_encode(['success' => false, 'error' => $clientMessage]);
            exit(1);
        }

        die($clientMessage);
    }

    return [$pdo, $dbname];
})();

// Backward compatibility alias
$conn = $pdo;
