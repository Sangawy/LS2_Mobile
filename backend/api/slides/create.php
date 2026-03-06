<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE');
header('Access-Control-Allow-Headers: Content-Type');

require_once '../../config/database.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode(['success' => false, 'error' => 'Method not allowed']);
    exit;
}

try {
    $input = json_decode(file_get_contents('php://input'), true);
    
    if (!$input) {
        throw new Exception('Invalid JSON input');
    }
    
    $title = $input['title'] ?? '';
    $subtitle = $input['subtitle'] ?? '';
    $image_url = $input['image_url'] ?? '';
    $link_url = $input['link_url'] ?? '';
    $is_active = $input['is_active'] ?? 1;
    $display_order = $input['display_order'] ?? 0;
    
    if (empty($title) || empty($image_url)) {
        throw new Exception('Title and image_url are required');
    }
    
    // Use the unified Database connection from config/database.php
    if (!isset($pdo) || !($pdo instanceof PDO)) {
        $db = new Database();               // create Database helper
        $pdo = $db->getConnection();        // obtain shared PDO
    }
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    
    $stmt = $pdo->prepare("INSERT INTO promotional_slides_tb (title, subtitle, image_url, link_url, is_active, display_order) VALUES (?, ?, ?, ?, ?, ?)");
    $stmt->execute([$title, $subtitle, $image_url, $link_url, $is_active, $display_order]);
    
    $slide_id = $pdo->lastInsertId();
    
    echo json_encode([
        'success' => true,
        'message' => 'Slide created successfully',
        'slide_id' => $slide_id
    ]);
} catch(Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'error' => $e->getMessage()
    ]);
}
?>
