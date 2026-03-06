<?php
// Centralized CORS control for all API endpoints

// List of allowed origins (add your production domain here)
$allowed_origins = [
    'https://ls-shaho.com',        // TODO: replace with your real domain
    'https://www.ls-shaho.com',    // optional www form
    'http://localhost',
    'http://127.0.0.1',
    'http://localhost:8080'
];

// Get the Origin header if present
$origin = (isset($_SERVER['HTTP_ORIGIN']) ? $_SERVER['HTTP_ORIGIN'] : '');
if ($origin && in_array($origin, $allowed_origins, true)) {
    // Reflect back only allowed origin
    header('Access-Control-Allow-Origin: ' . $origin);
    header('Vary: Origin');
}

// Typical CORS headers (methods/headers)
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Access-Control-Allow-Credentials: true');

// Handle preflight OPTIONS quickly
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}