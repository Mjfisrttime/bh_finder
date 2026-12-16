<?php

require_once __DIR__ . '/../config/database.php';

$isAllowed = PHP_SAPI === 'cli'
    || (
        env('APP_ENV', 'production') === 'local'
        && strtolower((string) env('APP_DEBUG', 'false')) === 'true'
        && in_array($_SERVER['REMOTE_ADDR'] ?? '', ['127.0.0.1', '::1'], true)
    );

if (!$isAllowed) {
    if (!headers_sent()) {
        http_response_code(403);
    }
    exit('Forbidden');
}

$DB_NAME = $dbname;

try {
    echo "<h2>📄 DATABASE SCHEMA FOR: " . htmlspecialchars($DB_NAME, ENT_QUOTES, 'UTF-8') . "</h2>";
    echo "<hr>";

    // Get all tables
    $tables = $pdo->query("SHOW TABLES")->fetchAll(PDO::FETCH_COLUMN);

    foreach ($tables as $table) {
        $safeTableHtml = htmlspecialchars($table, ENT_QUOTES, 'UTF-8');
        $safeTableSql = str_replace('`', '``', $table);

        echo "<h3>🔹 TABLE: <strong>{$safeTableHtml}</strong></h3>";

        // Get CREATE TABLE / CREATE VIEW schema
        $schema = $pdo->query("SHOW CREATE TABLE `{$safeTableSql}`")->fetch(PDO::FETCH_ASSOC);
        $ddl = is_array($schema) ? ($schema['Create Table'] ?? $schema['Create View'] ?? '') : '';

        echo "<pre style='background:#111; color:#0f0; padding:15px; border-radius:10px;'>";
        echo htmlspecialchars((string) $ddl, ENT_QUOTES, 'UTF-8');
        echo "</pre>";
    }

} catch (PDOException $e) {
    echo "<p style='color:red;'>❌ ERROR: " . htmlspecialchars($e->getMessage(), ENT_QUOTES, 'UTF-8') . "</p>";
}
