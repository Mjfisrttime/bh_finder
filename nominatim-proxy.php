<?php
/**
 * NOMINATIM CORS PROXY - FIXED WITH CURL
 * More reliable than file_get_contents
 */

// Restrict CORS to same origin only
$allowed_origin = (isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] === 'on' ? 'https' : 'http') . '://' . ($_SERVER['HTTP_HOST'] ?? 'localhost');
header("Access-Control-Allow-Origin: " . $allowed_origin);
header("Access-Control-Allow-Methods: GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=utf-8");

if ($_SERVER["REQUEST_METHOD"] === "OPTIONS") {
    http_response_code(200);
    exit();
}

// Get parameters
$query = isset($_GET["q"]) ? trim($_GET["q"]) : "";
$countrycodes = isset($_GET["countrycodes"]) ? $_GET["countrycodes"] : "ph";
$limit = isset($_GET["limit"]) ? intval($_GET["limit"]) : 5;

if (empty($query)) {
    http_response_code(400);
    echo json_encode(["error" => "Missing search query"]);
    exit();
}

// Build Nominatim URL
$nominatim_url = "https://nominatim.openstreetmap.org/search?" . http_build_query([
    "q" => $query,
    "countrycodes" => $countrycodes,
    "format" => "json",
    "limit" => $limit
]);

error_log("[Nominatim Proxy] Query: $query, URL: $nominatim_url");

// Use cURL (more reliable)
if (!function_exists('curl_init')) {
    http_response_code(500);
    echo json_encode(["error" => "cURL not installed"]);
    error_log("[Nominatim Proxy] ERROR: cURL not available");
    exit();
}

$ch = curl_init();
curl_setopt_array($ch, [
    CURLOPT_URL => $nominatim_url,
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_TIMEOUT => 10,
    CURLOPT_USERAGENT => "BH-Finder/1.0 (nominatim-proxy)",
    CURLOPT_SSL_VERIFYPEER => true,
    CURLOPT_FOLLOWLOCATION => true
]);

$response = curl_exec($ch);
$http_code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
$curl_error = curl_error($ch);
curl_close($ch);

// Check for errors
if ($curl_error) {
    http_response_code(503);
    echo json_encode(["error" => "Request failed: " . $curl_error]);
    error_log("[Nominatim Proxy] cURL Error: $curl_error");
    exit();
}

if ($http_code != 200) {
    http_response_code($http_code);
    echo json_encode(["error" => "Nominatim returned HTTP $http_code"]);
    error_log("[Nominatim Proxy] HTTP Error: $http_code, Response: $response");
    exit();
}

error_log("[Nominatim Proxy] Success! Found results");
echo $response;
exit();
?>