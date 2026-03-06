<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE');
header('Access-Control-Allow-Headers: Content-Type');

require_once '../../config/database.php';

if ($_SERVER['REQUEST_METHOD'] !== 'DELETE') {
    http_response_code(405);
    echo json_encode(['success' => false, 'error' => 'Method not allowed']);
    exit;
}

try {
    $input = json_decode(file_get_contents('php://input'), true);
    
    if (!$input) {
        throw new Exception('Invalid JSON input');
    }
    
    $warehouse_id = $input['id'] ?? '';
    
    if (empty($warehouse_id)) {
        throw new Exception('Warehouse ID is required');
    }
    
    // Use the unified Database connection from config/database.php
    // بەکارهێنانی پەیوەندی یەکگرتوو
    if (!isset($pdo) || !($pdo instanceof PDO)) {
        $db = new Database();
        $pdo = $db->getConnection();
    }
    
    // هێڵی کۆنی new PDO لابرا، تەنیا لە PDO ی یەکگرتوو بەکارهێنە
    // $pdo = new PDO("mysql:host=$host;dbname=$dbname;charset=utf8", $username, $password);
    
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    
    $stmt = $pdo->prepare("DELETE FROM warehouses_tb WHERE id = ?");
    $stmt->execute([$warehouse_id]);
    
    if ($stmt->rowCount() > 0) {
        echo json_encode([
            'success' => true,
            'message' => 'Warehouse deleted successfully'
        ]);
    } else {
        throw new Exception('Warehouse not found');
    }
} catch(Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'error' => $e->getMessage()
    ]);
}
?>
