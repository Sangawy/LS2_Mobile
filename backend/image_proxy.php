<?php
// Secure Image Proxy with CORS support
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit(0);
}

// Get the requested file path
$file_param = $_GET['path'] ?? '';

if (empty($file_param)) {
    http_response_code(400);
    die("No file specified");
}

// Security: Prevent directory traversal
$normalized_path = str_replace(['\\', '//'], '/', $file_param);
if (strpos($normalized_path, '..') !== false) {
    http_response_code(403);
    die("Invalid path");
}

// Define the base directory (root of backend)
$base_dir = __DIR__;
$real_path = realpath($base_dir . '/' . $normalized_path);

// Security Check: Access only allowed within backend directory
if ($real_path === false || strpos($real_path, $base_dir) !== 0) {
    http_response_code(404);
    die("File not found");
}

if (!file_exists($real_path)) {
    http_response_code(404);
    die("File not found on server");
}

// Serve the file
$ext = strtolower(pathinfo($real_path, PATHINFO_EXTENSION));
$mime_types = [
    'png' => 'image/png',
    'jpg' => 'image/jpeg',
    'jpeg' => 'image/jpeg',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    'svg' => 'image/svg+xml'
];

$content_type = $mime_types[$ext] ?? 'application/octet-stream';
header("Content-Type: $content_type");
header("Content-Length: " . filesize($real_path));

readfile($real_path);
?>
